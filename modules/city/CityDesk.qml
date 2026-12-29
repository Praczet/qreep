import QtQuick
import Quickshell
import Quickshell.Io

// Runs what the clerk decides: wildpaper with a list of arguments, never a shell. Knows its
// commands (`wildpaper help --json`), what is in the drawers, and the voice (clerk.json).
QtObject {
    id: rootCityDesk

    property var commands: null
    property string error: ""
    property var voice: null
    readonly property bool busy: runner.running || waiting !== null
    // What runs when its file is written: { file, text, argv }.
    property var waiting: null
    property string filesDir: Quickshell.env("HOME") + "/.cache/qreep/city"
    property bool stopping: false
    // Who asked for what runs: "console", "drawers" or "refinement".
    property string asker: ""

    // For the drawers: what is planned, who lives there, and the floors of the buildings
    // that were opened.
    property var planned: null
    property string plannedError: ""
    property var people: null
    property string peopleError: ""
    property var houses: ({})
    // What the signs can say, by who says it.
    property var slogans: null
    property string slogansError: ""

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

    readonly property CityReader planner: CityReader {
        onAnswered: (question, data, error) => {
            rootCityDesk.plannedError = error;
            if (data)
                rootCityDesk.planned = data.planned || [];
        }
    }

    readonly property CityReader census: CityReader {
        onAnswered: (question, data, error) => {
            rootCityDesk.peopleError = error;
            if (data)
                rootCityDesk.people = data;
        }
    }

    readonly property CityReader archivist: CityReader {
        onAnswered: (question, data, error) => {
            rootCityDesk.slogansError = error;
            if (data)
                rootCityDesk.slogans = data.voices || [];
        }
    }

    readonly property CityReader caretaker: CityReader {
        onAnswered: (question, data, error) => {
            // A building that cannot be read is one without floors.
            rootCityDesk.houses = Object.assign({}, rootCityDesk.houses, { [question[1]]: data ? data.building : { each_floor: [] } });
            if (error.length > 0)
                console.warn("City: the floors of " + question[1] + " are not shown: " + error);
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

    readonly property Process folder: Process {
        command: ["mkdir", "-p", "--", rootCityDesk.filesDir]

        onExited: exitCode => {
            if (exitCode !== 0) {
                rootCityDesk.unwritten("there is no folder for it");
                return;
            }
            // It writes nothing when the text is that of the last time, unless it forgets it.
            rootCityDesk.paper.path = "";
            rootCityDesk.paper.path = rootCityDesk.pathOf(rootCityDesk.waiting.file);
            rootCityDesk.patience.restart();
            rootCityDesk.paper.setText(rootCityDesk.waiting.text);
        }
    }

    readonly property FileView paper: FileView {
        preload: false
        atomicWrites: true
        printErrors: false

        onSaved: {
            if (!rootCityDesk.waiting)
                return;
            const argv = rootCityDesk.waiting.argv;

            rootCityDesk.patience.stop();
            rootCityDesk.waiting = null;
            rootCityDesk.run(argv, rootCityDesk.asker);
        }
        onSaveFailed: error => rootCityDesk.unwritten(FileViewError.toString(error))
    }

    // Some writes fail without a word.
    readonly property Timer patience: Timer {
        interval: 3000
        onTriggered: rootCityDesk.unwritten("no answer")
    }

    function unwritten(why) {
        if (!waiting)
            return;
        const path = pathOf(waiting.file);

        patience.stop();
        waiting = null;
        finished(1, "", "The file " + path + " was not written: " + why + ".", false);
    }

    function learn() {
        if (!helper.running)
            helper.running = true;
    }

    function openDrawers() {
        learn();
        houses = {};
        planner.ask(["events", "--planned", "--days", "14", "--json"]);
        census.ask(["tenants", "--json"]);
        archivist.ask(["slogans", "--json"]);
    }

    function openNumbers() {
        learn();
        if (!people)
            census.ask(["tenants", "--json"]);
    }

    function openHouse(name) {
        caretaker.ask(["tenants", name, "--json"]);
    }

    function run(argv, from) {
        if (busy)
            return;
        asker = from;
        stopping = false;
        runner.command = ["wildpaper"].concat(argv);
        runner.running = true;
    }

    // Writes `text` to a file of that name first: `argv` has its path from pathOf().
    function runFile(file, text, argv, from) {
        if (busy)
            return;
        asker = from;
        waiting = { file: file, text: text, argv: argv };
        folder.running = true;
    }

    function pathOf(file) {
        return filesDir + "/" + file;
    }

    function stop() {
        stopping = true;
        runner.running = false;
    }
}
