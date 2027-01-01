import QtQuick
import Quickshell
import Quickshell.Io

// Asks tools/bymysoul/bymysoul for the diagrams of a file, and remembers where you were.
// Nothing is written down: the file is the diagram.
QtObject {
    id: rootByMySoulService

    readonly property string tool: Quickshell.shellDir + "/tools/bymysoul/bymysoul"
    // Its own page is the first file, so it can show what it does.
    readonly property string guide: Quickshell.shellDir + "/modules/bymysoul/README.md"

    // {title, path, diagrams}
    property var file: null
    // Which diagram of the file, and the key of the element you are at.
    property int at: 0
    property string currentKey: ""
    property string error: ""

    property var job: null
    property var waiting: null

    property Process reader: Process {
        stdout: StdioCollector {
            id: answer
        }
        stderr: StdioCollector {
            id: complaint
        }
        onExited: code => {
            const done = rootByMySoulService.job;

            rootByMySoulService.job = null;
            if (rootByMySoulService.waiting) {
                Qt.callLater(rootByMySoulService.start);
                return;
            }
            if (code !== 0) {
                rootByMySoulService.error = complaint.text.trim() || "bymysoul stopped with exit " + code + ". Try it in a terminal: " + rootByMySoulService.tool + " " + done.path;
                // An old picture under a new name would lie.
                if (!rootByMySoulService.file || rootByMySoulService.file.path !== done.path)
                    rootByMySoulService.file = { title: done.path.replace(/^.*\//, ""), path: done.path, diagrams: [] };
            } else {
                const file = JSON.parse(answer.text);

                rootByMySoulService.error = "";
                rootByMySoulService.currentKey = done.currentKey;
                rootByMySoulService.at = Math.min(done.at, file.diagrams.length - 1);
                rootByMySoulService.file = file;
            }
            if (done.then)
                done.then();
        }
    }

    function start() {
        if (reader.running || !waiting)
            return;
        job = waiting;
        waiting = null;
        reader.command = [tool, job.path];
        reader.running = true;
    }

    function load(path, memory, then) {
        waiting = Object.assign({ path: path, at: 0, currentKey: "", then: then }, memory);
        start();
    }

    // The same file again, after an edit: you stay where you were.
    function reload(then) {
        load(file.path, { at: at, currentKey: currentKey }, then);
    }
}
