import QtQuick
import Quickshell.Io

// Asks wildpaper one question that is answered in JSON. Asked again while it waits, it
// answers the last question only.
Process {
    id: rootCityReader

    property var asked: []
    property var next: null

    signal answered(var question, var data, string error)

    stdout: StdioCollector {
        id: said
        waitForEnd: true
    }

    stderr: StdioCollector {
        id: complained
        waitForEnd: true
    }

    onExited: (exitCode, exitStatus) => {
        const question = asked;

        if (next) {
            const waiting = next;

            next = null;
            Qt.callLater(() => ask(waiting));
            return;
        }
        if (exitCode === 66) {
            answered(question, null, "wildpaper is not installed: there is no such command in PATH.");
            return;
        }
        try {
            const data = JSON.parse(said.text);

            answered(question, data.ok ? data : null, data.ok ? "" : String(data.error || "wildpaper refused."));
        } catch (problem) {
            answered(question, null, "`wildpaper " + question.join(" ") + "` did not answer in JSON. " + complained.text.trim().split("\n").pop());
        }
    }

    // The shell is here for the exit code only: the words are its arguments, not its code.
    function ask(words) {
        if (running) {
            next = words;
            return;
        }
        asked = words;
        command = ["sh", "-c", "command -v wildpaper >/dev/null || exit 66; exec wildpaper \"$@\"", "sh"].concat(words);
        running = true;
    }
}
