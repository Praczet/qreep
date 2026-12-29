import QtQuick
import Quickshell.Io

// Runs what the clerk types: wildpaper with a list of arguments, never a shell. Knows its
// commands (`wildpaper help --json`) and the voice (clerk.json).
QtObject {
    id: rootCityDesk

    property var commands: null
    property string error: ""
    property var voice: null
    readonly property bool busy: runner.running
    property bool stopping: false

    signal finished(int exitCode, string stdout, string stderr, bool stopped)

    readonly property CityConsoleText grammar: CityConsoleText {}

    readonly property FileView voiceFile: FileView {
        path: String(Qt.resolvedUrl("clerk.json")).replace("file://", "")
        watchChanges: true

        onFileChanged: reload()
        onLoaded: {
            try {
                rootCityDesk.voice = JSON.parse(text());
            } catch (problem) {
                console.warn("City: clerk.json is not used, it is not JSON: " + problem.message + ". The clerk keeps the last words that were right.");
            }
        }
    }

    readonly property Process helper: Process {
        command: ["sh", "-c", "command -v wildpaper >/dev/null || exit 66; exec wildpaper help --json"]

        stdout: StdioCollector {
            id: helpOut
            waitForEnd: true
        }

        stderr: StdioCollector {
            id: helpErr
            waitForEnd: true
        }

        onExited: (exitCode, exitStatus) => {
            const found = rootCityDesk.grammar.readHelp(helpOut.text, helpErr.text, exitCode);

            rootCityDesk.error = found.error;
            if (found.commands)
                rootCityDesk.commands = found.commands;
        }
    }

    readonly property Process runner: Process {
        environment: ({ NO_COLOR: "1", COLUMNS: "110" })

        stdout: StdioCollector {
            id: runOut
            waitForEnd: true
        }

        stderr: StdioCollector {
            id: runErr
            waitForEnd: true
        }

        onExited: (exitCode, exitStatus) => {
            rootCityDesk.finished(exitCode, runOut.text, runErr.text, rootCityDesk.stopping);
            // What `calm` can end has changed.
            rootCityDesk.learn();
        }
    }

    function learn() {
        if (!helper.running)
            helper.running = true;
    }

    function run(argv) {
        if (busy)
            return;
        stopping = false;
        runner.command = ["wildpaper"].concat(argv);
        runner.running = true;
    }

    function stop() {
        stopping = true;
        runner.running = false;
    }
}
