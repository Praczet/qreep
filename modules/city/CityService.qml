import QtQuick
import Quickshell.Io

// The only one that runs wildpaper. It asks when told to, and once a minute while
// `active` (the page is open). Keeps the last good answer, and the error of the last try.
QtObject {
    id: rootCityService

    property bool active: false
    property var report: null
    property var answeredAt: null
    property string error: ""
    readonly property bool loading: runner.running

    readonly property CityText words: CityText {}
    // For the terminal.
    readonly property CityDesk desk: CityDesk {}

    readonly property Process runner: Process {
        // The shell is here for the exit code: Process says nothing useful about a
        // program that does not exist.
        command: ["sh", "-c", "command -v wildpaper >/dev/null || exit 66; exec wildpaper status --json"]

        stdout: StdioCollector {
            id: answer
            waitForEnd: true
        }

        stderr: StdioCollector {
            id: complaint
            waitForEnd: true
        }

        onExited: (exitCode, exitStatus) => rootCityService.take(exitCode)
    }

    readonly property Timer again: Timer {
        interval: 60000
        repeat: true
        running: rootCityService.active
        onTriggered: rootCityService.refresh()
    }

    // It takes about a second. One that hangs would keep every later question waiting.
    readonly property Timer patience: Timer {
        interval: 20000
        running: rootCityService.runner.running
        onTriggered: rootCityService.runner.running = false
    }

    // What the AI says instead of the truth, for CityText. Edits show at once.
    property var lies: null
    readonly property FileView liesFile: FileView {
        path: String(Qt.resolvedUrl("lies.json")).replace("file://", "")
        watchChanges: true

        onFileChanged: reload()
        onLoaded: {
            const found = rootCityService.words.readLies(text());

            if (found.lies)
                rootCityService.lies = found.lies;
            else
                console.warn("City: lies.json is not used, " + found.error + " The AI keeps its last lies, or shows the truth.");
        }
    }

    function refresh() {
        if (!runner.running)
            runner.running = true;
    }

    function take(exitCode) {
        const found = words.read(answer.text, complaint.text, exitCode);

        error = found.error;
        if (found.report) {
            report = found.report;
            answeredAt = new Date();
        }
    }
}
