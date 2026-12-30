import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: rootRecordService

    // Alive while wf-recorder runs. Kept in a small state file, so a shell
    // restart can put the pill back on the bar and tell the truth about the
    // elapsed time. Paths are hardcoded here, not configurable; recordings
    // land in ~/Videos/qreep.
    readonly property string stateDir: Quickshell.env("HOME") + "/.cache/qreep/record"
    readonly property string statePath: stateDir + "/state.json"
    readonly property string pidPath: stateDir + "/wf-recorder.pid"
    readonly property string outputDir: Quickshell.env("HOME") + "/Videos/qreep"

    property var osd: null
    property bool recording: false
    property string mode: "region"
    // "off", "desktop" (what you hear) or "mic"
    property string audio: "off"
    readonly property RecordAudio audioChoices: RecordAudio {}
    property string filePath: ""
    property real startedAt: 0
    property string lastError: ""
    property date currentTime: new Date()

    signal started
    signal stopped(string savedPath)
    signal discarded
    signal acknowledged

    readonly property bool starting: pickerProcess.running || readyPending
    readonly property int elapsedSeconds: recording ? Math.max(0, Math.floor((currentTime.getTime() - startedAt) / 1000)) : 0
    readonly property string displayText: recording ? formatSeconds(elapsedSeconds) : "00:00"
    readonly property string stateText: recording ? "recording" : (pickerProcess.running ? "picking" : "idle")

    property bool readyPending: false
    property string pendingMode: "region"
    property string pendingStop: ""

    readonly property Timer tickTimer: Timer {
        interval: 1000
        repeat: true
        running: rootRecordService.recording
        triggeredOnStart: true
        onTriggered: rootRecordService.currentTime = new Date()
    }

    // slurp prints the selection geometry (or, with -o, an output's geometry)
    // in the "WxH+X+Y" form wf-recorder takes. Escape in slurp empties this,
    // which just means "never mind".
    readonly property Process pickerProcess: Process {
        stdout: StdioCollector {
            id: pickerStdout

            waitForEnd: true
        }

        onExited: (exitCode, exitStatus) => {
            const geometry = pickerStdout.text.trim();

            if (exitCode !== 0 || geometry.length === 0) {
                rootRecordService.readyPending = false;
                return;
            }

            rootRecordService.launchRecorder(geometry);
        }
    }

    // sh writes its own pid, then execs wf-recorder, so the pid in the file
    // is wf-recorder's. wf-recorder finalizes the container only on SIGINT,
    // and the file is how stop/discard (and a restarted shell) find it.
    // Process.signal() would do for a live recording; the file is for the rest.
    readonly property Process recorderProcess: Process {
        stderr: StdioCollector {
            id: recorderStderr

            waitForEnd: true
        }

        onExited: (exitCode, exitStatus) => {
            const savedPath = rootRecordService.filePath;

            rootRecordService.recording = false;

            if (rootRecordService.pendingStop === "discard") {
                rootRecordService.pendingStop = "";
                cleanFile(savedPath);
                persistState();
                discarded();
                return;
            }

            rootRecordService.pendingStop = "";

            if (exitCode !== 0)
                rootRecordService.lastError = "wf-recorder failed: " + recorderStderr.text.trim();

            rootRecordService.persistState();
            stopped(exitCode === 0 ? savedPath : "");
        }
    }

    // SIGINT for the save path; SIGKILL for the discard path. Both through the
    // pid file, so a manual wf-recorder outside Qreep is never any of our business.
    readonly property Process signaller: Process {}
    readonly property Process notifier: Process {}
    readonly property Process cleaner: Process {}
    readonly property Process stateWriter: Process {
        stderr: StdioCollector {
            id: stateWriteStderr

            waitForEnd: true
        }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                rootRecordService.lastError = "Record state write failed: " + stateWriteStderr.text.trim();
        }
    }

    readonly property FileView stateFile: FileView {
        path: rootRecordService.statePath
        preload: true
        watchChanges: true

        onLoaded: rootRecordService.loadState()
        onTextChanged: rootRecordService.loadState()
        onLoadFailed: error => {
            if (error !== FileViewError.FileNotFound)
                rootRecordService.lastError = "Record state load failed: " + FileViewError.toString(error);
        }
    }

    function requestStart(nextMode): string {
        if (recording || readyPending || pickerProcess.running)
            return "already recording";

        const normalized = nextMode === "output" ? "output" : "region";

        readyPending = true;
        pendingMode = normalized;

        // slurp reads predefined boxes from stdin whenever stdin is not a
        // tty, and Process hands it an open pipe, so without </dev/null it
        // waits for EOF forever and never draws. Same trick as the
        // screenshot script.
        pickerProcess.command = ["sh", "-c", "exec slurp \"$@\" </dev/null", "sh"].concat(normalized === "output" ? ["-o"] : []);
        pickDelay.restart();
        return "starting " + normalized;
    }

    // Wait for the panel's layer surface to unmap before slurp takes the
    // screen, same gap the screenshot dialog uses.
    readonly property Timer pickDelay: Timer {
        interval: 90
        repeat: false

        onTriggered: {
            rootRecordService.pickerProcess.running = true;

            // slurp says nothing about what it is for, so say what is wanted.
            if (rootRecordService.osd) {
                const cue = rootRecordService.pendingMode === "output" ? "Click the output to record" : "Draw the region to record";
                rootRecordService.osd.showMessage(cue, 5000, "bottom", "Pick a target", "media-record", 64, -1);
            }
        }
    }

    function launchRecorder(geometry) {
        const now = new Date();
        const stamp = now.getFullYear()
            + pad2(now.getMonth() + 1) + pad2(now.getDate())
            + "-" + pad2(now.getHours()) + pad2(now.getMinutes()) + pad2(now.getSeconds());
        const path = outputDir + "/qreep-" + stamp + ".mkv";
        // Positional shell params, not string replacement: geometry and paths
        // pass through untouched, whatever they contain.
        const script = 'mkdir -p "$1" "$2" && echo $$ > "$2/wf-recorder.pid" && exec wf-recorder -g "$3" -f "$4" ${5:+"$5"}';
        const command = [
            "sh",
            "-c",
            script,
            "sh",
            outputDir,
            stateDir,
            geometry,
            path,
            audioChoices.argument(audio)
        ];

        readyPending = false;
        mode = pendingMode;
        filePath = path;
        lastError = "";

        recorderProcess.command = command;
        recorderProcess.running = true;

        recording = true;
        startedAt = now.getTime();
        currentTime = new Date();
        persistState();
        started();

        if (osd)
            osd.showMessage((mode === "output" ? "Whole output, " : "Region, ") + audioChoices.choice(audio).said, 1600, "bottom", "Recording", "media-record", 64, -1);
    }

    function stop(): string {
        if (pickDelay.running || pickerProcess.running) {
            cancelPick();
            return "cancelled";
        }

        if (!recording)
            return "not recording";

        pendingStop = "save";
        signaller.command = ["sh", "-c", "kill -INT \"$(cat '" + pidPath + "')\" 2>/dev/null"];
        signaller.running = true;
        acknowledged();
        return "stopping";
    }

    function discard(): string {
        if (pickDelay.running || pickerProcess.running) {
            cancelPick();
            return "cancelled";
        }

        if (!recording)
            return "not recording";

        pendingStop = "discard";
        signaller.command = ["sh", "-c", "kill -KILL \"$(cat '" + pidPath + "')\" 2>/dev/null"];
        signaller.running = true;
        acknowledged();
        return "discarding";
    }

    // Covers the gap before slurp starts too, or readyPending outlives the pick.
    function cancelPick() {
        pickDelay.stop();
        pickerProcess.running = false;
        readyPending = false;
    }

    function setAudio(value): string {
        audio = audioChoices.normalize(value);
        persistState();
        return "audio: " + audio;
    }

    function cleanFile(path) {
        if (!path || path.length === 0)
            return;

        cleaner.running = false;
        cleaner.command = ["rm", "-f", path];
        cleaner.startDetached();
    }

    function formatSeconds(totalSeconds) {
        const total = Math.max(0, Math.floor(totalSeconds));
        const hours = Math.floor(total / 3600);
        const minutes = Math.floor((total % 3600) / 60);
        const seconds = total % 60;

        if (hours > 0)
            return pad2(hours) + ":" + pad2(minutes) + ":" + pad2(seconds);

        return pad2(minutes) + ":" + pad2(seconds);
    }

    function pad2(value) {
        return String(value).padStart(2, "0");
    }

    function loadState() {
        const contents = stateFile.text().trim();

        if (contents.length === 0)
            return;

        try {
            applyState(JSON.parse(contents));
        } catch (error) {
            lastError = "Record state JSON error: " + error;
        }
    }

    function applyState(payload) {
        if (!payload || typeof payload !== "object")
            return;

        // The audio choice is the only thing a restart is allowed to learn.
        // A recording that used to run gets verified against the pid file,
        // which only sh and wf-recorder ever wrote; if the pid is gone, the
        // pill has no business saying it is still going.
        audio = audioChoices.stored(payload);

        if (payload.recording) {
            mode = payload.mode === "output" ? "output" : "region";
            startedAt = Number(payload.startedAt) || 0;
            filePath = String(payload.filePath || "");
            recording = true;
            currentTime = new Date();
            verifyAlive();
        }
    }

    // kill -0 asks nothing but "does it exist". A dead wf-recorder means the
    // recording ended while the shell was not looking; the file, if any, stays.
    readonly property Process aliveCheck: Process {
        onExited: (exitCode, exitStatus) => {
            const service = rootRecordService;

            if (exitCode === 0 || !service.recording || service.recorderProcess.running)
                return;

            const asked = service.pendingStop;
            const path = service.filePath;

            service.pendingStop = "";
            service.recording = false;
            service.persistState();
            if (asked === "discard") {
                service.cleanFile(path);
                service.discarded();
            } else if (asked === "save") {
                service.stopped(path);
            }
        }
    }

    // After a reload the recorder is no child of this shell and its exit is never told,
    // so the pill has to look for itself. Otherwise it stays, and no click removes it.
    readonly property Timer orphanWatch: Timer {
        interval: 1000
        repeat: true
        running: rootRecordService.recording && !rootRecordService.recorderProcess.running
        onTriggered: rootRecordService.verifyAlive()
    }

    function verifyAlive() {
        aliveCheck.command = ["sh", "-c", "kill -0 \"$(cat '" + pidPath + "')\" 2>/dev/null"];
        aliveCheck.running = true;
    }

    function persistState() {
        const state = {
            version: 1,
            recording: recording,
            mode: mode,
            audio: audio,
            startedAt: startedAt,
            filePath: recording ? filePath : "",
            savedAt: Date.now()
        };

        stateWriter.running = false;
        stateWriter.command = [
            "python3",
            "-c",
            "import json, os, sys\npath = sys.argv[1]\npayload = json.loads(sys.argv[2])\nos.makedirs(os.path.dirname(path), exist_ok=True)\nwith open(path, 'w', encoding='utf-8') as handle:\n    json.dump(payload, handle, indent=2)\n    handle.write('\\n')",
            statePath,
            JSON.stringify(state)
        ];
        stateWriter.running = true;
    }

    function notifySaved(savedPath) {
        if (!savedPath || savedPath.length === 0) {
            notifier.running = false;
            notifier.command = [
                "notify-send",
                "--app-name=Qreep Record",
                "--urgency=normal",
                "Recording stopped",
                lastError.length > 0 ? lastError : "The file did not make it."
            ];
            notifier.startDetached();
            return;
        }

        notifier.running = false;
        notifier.command = [
            "notify-send",
            "--app-name=Qreep Record",
            "--urgency=normal",
            "Recording saved",
            savedPath
        ];
        notifier.startDetached();
    }
}
