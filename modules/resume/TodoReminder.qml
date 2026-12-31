import QtQuick
import Quickshell
import Quickshell.Io

// One notification for a todo on its SCHEDULED or DEADLINE day. What is due, and what you
// were told already, is decided by tools/resume/reminders.py; this asks it now and then,
// and again at the moment the next one is due.
Scope {
    id: rootTodoReminder

    required property QtObject rt
    property string problem: ""
    // Todos whose day is today or gone, and those of the coming week, for the bar pill.
    property var due: []
    property var coming: []

    ResumeText {
        id: wording
    }

    Timer {
        id: clock

        interval: rootTodoReminder.rt.reminderFirstDelay
        running: true
        onTriggered: rootTodoReminder.check()
    }

    Process {
        id: checker

        command: ["python3", Quickshell.shellDir + "/tools/resume/reminders.py"]
        stdout: StdioCollector {
            id: checkerOutput
            waitForEnd: true
        }
        stderr: StdioCollector {
            id: checkerErrors
            waitForEnd: true
        }

        onExited: exitCode => {
            let wait = rootTodoReminder.rt.reminderInterval;

            try {
                if (exitCode !== 0)
                    throw new Error(checkerErrors.text.trim().split("\n").pop());

                const answer = JSON.parse(checkerOutput.text);

                rootTodoReminder.problem = "";
                rootTodoReminder.due = answer.due;
                rootTodoReminder.coming = answer.coming;
                rootTodoReminder.notify(answer.todos);
                // A second late, so it is never a moment too early.
                if (answer.nextInSeconds !== null)
                    wait = Math.min(wait, answer.nextInSeconds * 1000 + 1000);
            } catch (failure) {
                rootTodoReminder.problem = failure.message || "tools/resume/reminders.py failed";
                console.warn("qreep-resume: todo reminders:", rootTodoReminder.problem);
            }
            clock.interval = wait;
            clock.restart();
        }
    }

    function check() {
        checker.running = true;
    }

    function notify(todos) {
        if (todos.length === 0)
            return;

        const one = todos.length === 1;
        const title = one ? "To do " + wording.due(todos[0], new Date()) : todos.length + " todos are due";
        const body = todos.map(item => wording.todo(item, new Date()).text).join("\n");
        const open = one ? ["xdg-open", todos[0].url] : ["quickshell", "-c", "qreep", "ipc", "call", "qreep-resume", "showMe"];

        // notify-send waits for the button, so it runs on its own. Arguments, never pasted
        // into the script: the text comes from a note.
        Quickshell.execDetached(["sh", "-c", "title=$1 body=$2 label=$3; shift 3; [ \"$(notify-send --app-name='Qreep Todo' --icon=view-list-symbolic --action=open=\"$label\" -- \"$title\" \"$body\")\" = open ] && exec \"$@\"", "qreep-todo", title, body, one ? "Open in Logseq" : "Show them"].concat(open));
    }
}
