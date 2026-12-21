import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Tells you when something is wrong, and is not there when nothing is. The checks
// live in tools/doctor/doctor.py; this runs them, notifies once per problem, and
// owns the card. The bar shows a pill while `problems` is not empty.
Scope {
    id: rootDoctor

    required property QtObject theme

    readonly property QtObject dt: theme.modules.doctor
    property bool open: false
    property var targetScreen: null
    // [{ id, level: "urgent"|"warning", title, detail, command, since, fresh }], urgent first.
    property var problems: []
    // [{ check, reason }]: could not look, which is not the same as fine.
    property var skipped: []
    property int putOff: 0
    property real checkedAt: 0
    property string failure: ""
    readonly property string level: problems.length === 0 ? "" : problems[0].level
    readonly property bool checking: runner.running
    property var queue: []

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-doctor"

        function toggle(): void {
            if (rootDoctor.open)
                rootDoctor.hide();
            else
                rootDoctor.show();
        }

        function showMe(): void {
            rootDoctor.show();
        }

        function hideMe(): void {
            rootDoctor.hide();
        }

        function check(): void {
            rootDoctor.ask(["check"]);
        }

        function later(id: string, time: string): string {
            return rootDoctor.later(id, time);
        }

        function state(): string {
            return JSON.stringify({
                level: rootDoctor.level,
                problems: rootDoctor.problems.map(problem => ({
                            id: problem.id,
                            level: problem.level,
                            title: problem.title
                        })),
                putOff: rootDoctor.putOff,
                skipped: rootDoctor.skipped,
                checkedAt: rootDoctor.checkedAt,
                failure: rootDoctor.failure
            });
        }
    }

    Timer {
        interval: rootDoctor.dt.firstCheckDelay
        running: true
        onTriggered: rootDoctor.ask(["check"])
    }

    Timer {
        interval: rootDoctor.dt.checkInterval
        repeat: true
        running: true
        onTriggered: rootDoctor.ask(["check"])
    }

    Process {
        id: runner

        stdout: StdioCollector {
            id: runnerOutput
            waitForEnd: true
        }
        stderr: StdioCollector {
            id: runnerErrors
            waitForEnd: true
        }

        onExited: exitCode => {
            rootDoctor.apply(exitCode);
            rootDoctor.runNext();
        }
    }

    Process {
        id: notifier
    }

    Timer {
        id: closeTimer

        interval: rootDoctor.dt.animationDuration + 40
    }

    LazyLoader {
        active: rootDoctor.open || closeTimer.running

        DoctorPanel {
            controller: rootDoctor
            theme: rootDoctor.theme
            targetScreen: rootDoctor.targetScreen
        }
    }

    // One at a time: each run rewrites the same notes file.
    function ask(words) {
        const same = queue.some(waiting => waiting.join(" ") === words.join(" "));

        if (!same)
            queue = queue.concat([words]);
        if (!runner.running)
            runNext();
    }

    function runNext() {
        if (queue.length === 0)
            return;

        runner.command = ["python3", Quickshell.shellDir + "/tools/doctor/doctor.py"].concat(queue[0]);
        queue = queue.slice(1);
        runner.running = true;
    }

    function apply(exitCode) {
        try {
            if (exitCode !== 0)
                throw new Error(runnerErrors.text.trim().split("\n").pop());

            const answer = JSON.parse(runnerOutput.text);

            problems = answer.problems;
            skipped = answer.skipped;
            putOff = answer.putOff;
            checkedAt = answer.checkedAt;
            failure = "";
            notify(problems.filter(problem => problem.fresh));
        } catch (error) {
            // Keep the last answer: a broken doctor does not make anyone healthy.
            failure = error.message || "tools/doctor/doctor.py failed";
            console.warn("qreep-doctor:", failure);
        }
    }

    function notify(fresh) {
        if (fresh.length === 0)
            return;

        const urgent = fresh.some(problem => problem.level === "urgent");
        const title = fresh.length === 1 ? fresh[0].title : fresh.length + " things are wrong";
        const body = fresh.length === 1 ? fresh[0].detail : fresh.map(problem => problem.title).join("\n");

        notifier.command = ["notify-send", "--app-name=Qreep Doctor", "--icon=dialog-warning-symbolic", "--urgency=" + (urgent ? "critical" : "normal"), title, body + "\nWhat to do: click the stethoscope in the bar."];
        notifier.startDetached();
    }

    // time: 1d or 1w, as doctor.py takes them.
    function later(id, time): string {
        if (["1d", "1w"].indexOf(time) < 0)
            return "use 1d or 1w";
        if (!problems.some(problem => problem.id === id))
            return "no such problem: " + id;

        ask(["later", id, time]);
        return "quiet about " + id + " for " + time;
    }

    function show() {
        targetScreen = Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name) || Quickshell.screens[0] || null;
        open = true;
        // You may have just fixed it.
        ask(["check"]);
    }

    function hide() {
        if (!open)
            return;

        closeTimer.restart();
        open = false;
    }
}
