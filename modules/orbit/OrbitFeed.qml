import QtQuick
import Quickshell.Io

// Runs one itemsFrom command and hands back the children it printed: a JSON
// array of nodes, or one node with `items`. Runs once per Orbit open. A hang,
// a non-zero exit or bad JSON breaks only the node that asked.
Process {
    id: rootOrbitFeed

    required property string key
    required property int timeout

    property bool finished: false

    // The result goes out as JSON text, not as an object: passing a JS object
    // through a signal turns its nested arrays into Qt lists, which are not
    // Arrays any more, and every exec/ipc in the feed would stop working.
    signal answered(string key, string resultJson)

    running: true

    stdout: StdioCollector {
        id: output

        waitForEnd: true
    }

    stderr: StdioCollector {
        id: errors

        waitForEnd: true
    }

    readonly property Timer deadline: Timer {
        interval: rootOrbitFeed.timeout
        running: true
        repeat: false

        onTriggered: rootOrbitFeed.finish({
            error: "itemsFrom gave no answer in " + rootOrbitFeed.timeout + " ms"
        })
    }

    onExited: exitCode => {
        if (exitCode !== 0) {
            finish({
                error: "itemsFrom exited " + exitCode + (errors.text.trim() ? ": " + errors.text.trim() : "")
            });
            return;
        }

        let value;

        try {
            value = JSON.parse(output.text);
        } catch (parseError) {
            finish({
                error: "itemsFrom printed no JSON: " + parseError.message
            });
            return;
        }

        const items = Array.isArray(value) ? value : value && Array.isArray(value.items) ? value.items : null;

        if (!items) {
            finish({
                error: "itemsFrom must print an array of nodes or a node with items"
            });
            return;
        }

        finish({
            items: items.map(item => sanitize(item))
        });
    }

    function finish(result) {
        if (finished)
            return;

        finished = true;
        deadline.stop();
        if (running)
            running = false;
        answered(key, JSON.stringify(result));
    }

    // What a feed returns cannot ask for another feed: no chains, no loops.
    function sanitize(node) {
        if (!node || typeof node !== "object")
            return {};

        const copy = Object.assign({}, node);

        delete copy.itemsFrom;
        copy.fromFeed = true;
        if (Array.isArray(copy.items))
            copy.items = copy.items.map(child => sanitize(child));
        return copy;
    }
}
