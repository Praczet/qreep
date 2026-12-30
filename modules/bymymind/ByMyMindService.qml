import QtQuick
import Quickshell
import Quickshell.Io

// Asks tools/bymymind/bymymind for the map of a file, and remembers what you had open in
// it. Nothing is written down: the file is the map.
QtObject {
    id: rootByMyMindService

    readonly property string tool: Quickshell.shellDir + "/tools/bymymind/bymymind"
    // Its own page is the first map, so it can explain itself.
    readonly property string guide: Quickshell.shellDir + "/modules/bymymind/README.md"

    property var map: null
    // Keys of unfolded nodes. Null: a new map, which starts the way its hints say.
    property var opened: null
    property string currentKey: ""
    property bool wide: false
    property string error: ""
    // {heading, words} to arrive at, once.
    property var wanted: null
    // The maps you came through, by their links.
    property var trail: []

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
            const done = rootByMyMindService.job;

            rootByMyMindService.job = null;
            if (rootByMyMindService.waiting) {
                Qt.callLater(rootByMyMindService.start);
                return;
            }
            if (code !== 0) {
                rootByMyMindService.error = complaint.text.trim() || "bymymind stopped with exit " + code + ". Try it in a terminal: " + rootByMyMindService.tool + " " + done.path;
            } else {
                rootByMyMindService.error = "";
                rootByMyMindService.trail = done.trail;
                rootByMyMindService.opened = done.opened;
                rootByMyMindService.currentKey = done.currentKey;
                rootByMyMindService.wide = done.wide;
                rootByMyMindService.wanted = done.wanted;
                rootByMyMindService.map = JSON.parse(answer.text);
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

    // `memory`: {opened, currentKey, wide, trail}; what is missing starts fresh.
    function load(path, memory, then) {
        waiting = Object.assign({ path: path, opened: null, currentKey: "", wide: false, trail: [], wanted: null, then: then }, memory);
        start();
    }

    function place() {
        return { path: map.path, opened: opened, currentKey: currentKey, wide: wide };
    }

    // The same file again, after an edit: your folds stay.
    function reload(then) {
        load(map.path, Object.assign(place(), { trail: trail }), then);
    }

    function follow(path) {
        load(path, { trail: trail.concat([place()]) }, null);
    }

    function back() {
        if (trail.length > 0)
            load(trail[trail.length - 1].path, Object.assign({}, trail[trail.length - 1], { trail: trail.slice(0, -1) }), null);
    }
}
