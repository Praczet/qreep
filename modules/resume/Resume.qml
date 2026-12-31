import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

// "Where was I?": the projects you touched last and what they wait for. Opens on
// request, and greets you after a long break. The page stores nothing: the answer comes
// from git, QuestLogs, session files and kip each time (tools/resume/resume.py).
Scope {
    id: rootResume

    required property QtObject theme
    property QtObject placesController: null
    // Runs what the "Open with" list offers for a todo's file.
    property QtObject kipController: null

    readonly property QtObject rt: theme.modules.resume
    property bool open: false
    // Nobody asked for it, so it leaves by itself.
    property bool greeting: false
    readonly property alias reminder: todoReminder
    property var targetScreen: null
    property var projects: []
    property var errors: []
    // At work only work projects are shown; resume.py decides, by the monitor profile.
    property bool atWork: false
    // Open Logseq todos: the ones with a day near today, the newest without one, how many
    // more there are, and why there are none.
    property var dated: []
    property var todos: []
    property int todoMore: 0
    property string todoProblem: ""
    property string problem: ""
    property bool loaded: false
    property real now: Date.now() / 1000
    property real idleSince: 0
    // How long the break before a greeting was, in seconds; 0 when nobody knows.
    property real awaySeconds: 0

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-resume"

        function toggle(): void {
            if (rootResume.open && !rootResume.greeting)
                rootResume.hide();
            else
                rootResume.show(false);
        }

        function showMe(): void {
            rootResume.show(false);
        }

        function hideMe(): void {
            rootResume.hide();
        }

        // What a long break does. For trying it without the break.
        function greet(): void {
            rootResume.awaySeconds = 0;
            rootResume.show(true);
        }

        // The lock script (Adam's hypr/scripts/lock.sh) calls this after every unlock.
        function unlocked(seconds: int): string {
            if (seconds < rootResume.rt.lockedMinutes * 60)
                return "too short";
            if (rootResume.open && !rootResume.greeting)
                return "already open";

            // The first key press may have greeted you behind the lock already. Start over,
            // so the card is fresh and stays its full time.
            greetingTimer.stop();
            rootResume.awaySeconds = seconds;
            rootResume.show(true);
            greetingTimer.start();
            return "greeting";
        }

        function state(): string {
            return "open=" + rootResume.open + " greeting=" + rootResume.greeting + " atWork=" + rootResume.atWork + " due=" + rootResume.reminder.due.length + " projects=" + rootResume.projects.map(project => project.id).join(",") + (rootResume.problem.length > 0 ? " problem=" + rootResume.problem : "");
        }
    }

    // The machine suspends in the middle of a break, and timers sleep with it. So this
    // only notices that you left; the clock says for how long.
    IdleMonitor {
        timeout: rootResume.rt.idleSeconds
        respectInhibitors: false

        onIsIdleChanged: {
            if (isIdle) {
                rootResume.idleSince = Date.now() - rootResume.rt.idleSeconds * 1000;
                return;
            }

            if (rootResume.idleSince > 0 && !rootResume.open && Date.now() - rootResume.idleSince >= rootResume.rt.awayMinutes * 60000) {
                rootResume.awaySeconds = (Date.now() - rootResume.idleSince) / 1000;
                rootResume.show(true);
            }
            rootResume.idleSince = 0;
        }
    }

    TodoReminder {
        id: todoReminder

        rt: rootResume.rt
    }

    Process {
        id: reader

        command: ["python3", Quickshell.shellDir + "/tools/resume/resume.py"]
        stdout: StdioCollector {
            id: readerOutput
            waitForEnd: true
        }
        stderr: StdioCollector {
            id: readerErrors
            waitForEnd: true
        }

        onExited: exitCode => {
            rootResume.now = Date.now() / 1000;
            try {
                if (exitCode !== 0)
                    throw new Error(readerErrors.text.trim().split("\n").pop());

                const answer = JSON.parse(readerOutput.text);
                rootResume.projects = answer.projects;
                rootResume.errors = answer.errors;
                rootResume.atWork = answer.atWork;
                rootResume.todos = answer.todos;
                rootResume.dated = answer.dated;
                rootResume.todoMore = answer.todoMore;
                rootResume.todoProblem = answer.todoProblem;
                rootResume.problem = "";
            } catch (failure) {
                rootResume.problem = failure.message || "tools/resume/resume.py failed";
            }
            rootResume.loaded = true;
        }
    }

    Timer {
        id: greetingTimer

        running: rootResume.open && rootResume.greeting
        interval: rootResume.rt.greetingDuration
        onTriggered: rootResume.hide()
    }

    Timer {
        id: closeTimer

        interval: rootResume.rt.exitDuration + 40
    }

    LazyLoader {
        active: (rootResume.open && rootResume.loaded) || closeTimer.running

        ResumePanel {
            controller: rootResume
            theme: rootResume.theme
            targetScreen: rootResume.targetScreen
        }
    }

    function show(asGreeting) {
        greeting = asGreeting;
        targetScreen = Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name) || Quickshell.screens[0] || null;
        loaded = false;
        reader.running = true;
        reminder.check();
        open = true;
    }

    function hide() {
        if (!open)
            return;

        closeTimer.restart();
        open = false;
    }

    function openProject(id) {
        hide();
        if (placesController)
            placesController.showProject(id);
    }

    // You are choosing something: a greeting must not leave under your hands.
    function stay() {
        greetingTimer.stop();
    }

    function openFile(path, option) {
        hide();
        if (kipController)
            kipController.runAction({ absolutePath: path, path: path, file: path.replace(/^.*\//, "") }, option);
        else
            console.warn("qreep-resume: nothing here can open", path);
    }

    function openTodo(url) {
        const command = ["xdg-open", url];

        hide();
        // A Logseq that is still starting forgets which page it was asked for; KIP asks again.
        if (kipController && !kipController.logseqRunning())
            kipController.waitForLogseq(command);
        Quickshell.execDetached(command);
    }
}
