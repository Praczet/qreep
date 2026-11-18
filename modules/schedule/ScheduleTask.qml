import QtQuick
import Quickshell
import Quickshell.Io

// One scheduled change and its state file. The steps:
//
//   should  the time came (or `run` was called); onShould runs, if any
//   can     waiting for "canI": "yes" in the state file. Anyone may write it:
//           Mox when he has arrived, a script, `qreep-schedule allow <id>`.
//           No onShould means no gate: Qreep says yes itself.
//   doing   the `do` action runs
//   done    lastDoneAt is stamped and onDone runs. Qreep's part ends here.
//
// The state file is ~/.cache/qreep/schedule/<id>.json and is the truth: the
// steps are written there, and the gate is read from there.
Scope {
    id: rootScheduleTask

    required property var spec
    required property QtObject controller
    required property string statePath

    readonly property string id: String(spec.id)
    readonly property int canTimeoutSeconds: Math.max(1, Number(spec.canTimeoutSeconds) || controller.defaultCanTimeoutSeconds)
    readonly property int doTimeoutSeconds: Math.max(1, Number(spec.doTimeoutSeconds) || controller.defaultDoTimeoutSeconds)
    readonly property bool gated: controller.commandFor(spec.onShould) !== null
    // Off: its times pass without a run. `run` over IPC still works, on purpose.
    readonly property bool enabled: spec.enabled !== false

    property bool loaded: false
    // First time this id is seen: no state file yet. It is stamped "done as of
    // now" (once the folder exists), so a new task waits for its first real
    // time instead of firing the moment it is saved.
    property bool needsSeed: false
    property string step: "idle"
    property string canI: "no"
    property string occurrence: ""
    property string stepSince: ""
    property string lastDoneAt: ""
    property bool timedOut: false
    property int doExitCode: -1
    property string lastError: ""

    readonly property bool busy: step === "should" || step === "can" || step === "doing"

    readonly property FileView stateFile: FileView {
        path: rootScheduleTask.statePath
        preload: true
        watchChanges: true
        atomicWrites: true

        onFileChanged: reload()
        onLoaded: rootScheduleTask.applyFile(text())
        onLoadFailed: error => {
            // No file yet is a task that never ran; anything else is worth a word.
            if (error !== FileViewError.FileNotFound) {
                rootScheduleTask.lastError = "state file: " + FileViewError.toString(error);
            } else {
                rootScheduleTask.lastDoneAt = new Date().toISOString();
                rootScheduleTask.needsSeed = true;
            }
            rootScheduleTask.loaded = true;
            rootScheduleTask.controller.taskLoaded();
        }
    }

    // While waiting at the gate: re-read every second (an atomic rename can
    // slip past a file watch), and give up waiting after canTimeoutSeconds.
    readonly property Timer gatePoll: Timer {
        interval: 1000
        repeat: true
        running: rootScheduleTask.step === "can"
        onTriggered: rootScheduleTask.stateFile.reload()
    }

    readonly property Timer gateTimeout: Timer {
        interval: rootScheduleTask.canTimeoutSeconds * 1000
        repeat: false
        onTriggered: {
            if (rootScheduleTask.step !== "can")
                return;
            rootScheduleTask.timedOut = true;
            rootScheduleTask.enterDoing();
        }
    }

    // `do` is waited for, so "done" means it finished, not just that it began.
    readonly property Process doRunner: Process {
        onExited: exitCode => {
            rootScheduleTask.doExitCode = exitCode;
            rootScheduleTask.doTimeout.stop();
            rootScheduleTask.enterDone();
        }
    }

    readonly property Timer doTimeout: Timer {
        interval: rootScheduleTask.doTimeoutSeconds * 1000
        repeat: false
        onTriggered: {
            if (rootScheduleTask.step !== "doing")
                return;
            rootScheduleTask.doRunner.running = false;
            rootScheduleTask.lastError = "do took longer than " + rootScheduleTask.doTimeoutSeconds + " s";
            rootScheduleTask.enterDone();
        }
    }

    function applyFile(text) {
        let payload = null;

        try {
            payload = JSON.parse(String(text || "{}"));
        } catch (error) {
            lastError = "state file is not JSON";
        }

        if (payload && typeof payload === "object") {
            lastDoneAt = String(payload.lastDoneAt || lastDoneAt);
            // Only the gate is taken from outside while we wait at it; the
            // steps are ours. Anything else written there is ignored.
            if (step === "can" && String(payload.canI || "") === "yes") {
                canI = "yes";
                gateTimeout.stop();
                enterDoing();
            }
        }

        if (!loaded) {
            loaded = true;
            controller.taskLoaded();
        }
    }

    function write() {
        stateFile.setText(JSON.stringify({
            schemaVersion: 1,
            id: id,
            at: String(spec.at),
            group: String(spec.group || ""),
            step: step,
            canI: canI,
            gated: gated,
            occurrence: occurrence,
            stepSince: stepSince,
            lastDoneAt: lastDoneAt,
            timedOut: timedOut,
            doExitCode: doExitCode
        }, null, 2) + "\n");
    }

    function setStep(next) {
        step = next;
        stepSince = new Date().toISOString();
        write();
    }

    // Should-I: start the run. `when` is the occurrence it answers to.
    function start(when): string {
        if (busy)
            return id + ": already at " + step;

        occurrence = when;
        timedOut = false;
        doExitCode = -1;
        lastError = "";
        canI = gated ? "waiting" : "yes";
        setStep("should");

        if (!gated) {
            enterCan();
            return id + ": no gate, switching";
        }

        controller.runAction(spec.onShould);
        enterCan();
        return id + ": waiting at the gate (" + canTimeoutSeconds + " s)";
    }

    function enterCan() {
        setStep("can");
        if (canI === "yes") {
            enterDoing();
            return;
        }
        gateTimeout.restart();
    }

    // Can-I answered from IPC: same as someone writing "canI": "yes".
    function allow(): string {
        if (step !== "can")
            return id + ": not waiting (step " + step + ")";
        canI = "yes";
        gateTimeout.stop();
        enterDoing();
        return id + ": allowed";
    }

    function enterDoing() {
        if (step === "doing" || step === "done")
            return;

        setStep("doing");

        const command = controller.commandFor(spec.do);

        if (!command) {
            lastError = "do needs a non-empty exec or ipc array";
            enterDone();
            return;
        }
        doRunner.command = command;
        doRunner.running = true;
        doTimeout.restart();
    }

    function enterDone() {
        if (step === "done")
            return;

        lastDoneAt = new Date().toISOString();
        setStep("done");
        if (spec.onDone)
            controller.runAction(spec.onDone);
    }

    // An off task's time came: mark it passed without running anything.
    function skip() {
        lastDoneAt = new Date().toISOString();
        write();
    }

    function describe() {
        return {
            id: id,
            enabled: enabled,
            at: String(spec.at),
            group: String(spec.group || ""),
            step: step,
            canI: canI,
            gated: gated,
            occurrence: occurrence,
            lastDoneAt: lastDoneAt,
            timedOut: timedOut,
            doExitCode: doExitCode,
            error: lastError
        };
    }
}
