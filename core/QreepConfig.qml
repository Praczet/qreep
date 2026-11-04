import QtQuick
import Quickshell
import Quickshell.Io

// ~/.config/qreep/settings.json: what Adam changed, and nothing else. Defaults
// stay with whoever asks, so a missing key or a missing file just means default.
// Keys are dotted paths into nested JSON, like "bar.hiddenPills".
//
// get() and list() read `values`, so a binding that calls them updates by itself
// when the file changes, whoever changed it.
QtObject {
    id: rootQreepConfig

    readonly property string path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/qreep/settings.json"
    property QtObject log: null
    property var values: ({})
    // The file exists but is not usable. Keep the last good values and refuse to
    // write: a typo in a hand edit should not cost Adam the rest of the file.
    property bool fileBroken: false
    property string lastText: ""

    readonly property FileView file: FileView {
        path: rootQreepConfig.path
        // The bar reads this on startup; waiting beats drawing the defaults first.
        blockLoading: true
        // Waits for each write, so the watcher can't read back an older one.
        blockWrites: true
        watchChanges: true
        printErrors: false

        onFileChanged: reload()
        onLoaded: rootQreepConfig.applyText(text())
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                rootQreepConfig.applyText("{}");
        }
    }

    Component.onCompleted: applyText(file.text() || "{}")

    function get(key, fallback) {
        const parts = String(key).split(".");
        let node = values;

        for (let index = 0; index < parts.length; index++) {
            if (node === null || typeof node !== "object" || !(parts[index] in node))
                return fallback;

            node = node[parts[index]];
        }

        return node;
    }

    // A hand-edited file can hold anything; list consumers should not have to care.
    function list(key, fallback) {
        const value = get(key, fallback);

        return Array.isArray(value) ? value : (fallback || []);
    }

    // The theme's typed readers. A wrong type or out-of-range number in a hand edit
    // gets the fallback or the nearest limit, not a broken QML binding.
    function bool(key, fallback) {
        const value = get(key, fallback);

        return typeof value === "boolean" ? value : fallback;
    }

    function int(key, fallback, minimum, maximum) {
        const value = get(key, fallback);

        return Number.isInteger(value) ? Math.max(minimum, Math.min(maximum, value)) : fallback;
    }

    function choice(key, fallback, options) {
        const value = get(key, fallback);

        return options.indexOf(value) >= 0 ? value : fallback;
    }

    function set(key, value) {
        return change(key, () => value);
    }

    // Back to the default. Drops parents that end up empty.
    function unset(key) {
        return change(key, null);
    }

    function change(key, makeValue) {
        if (fileBroken) {
            warn("Not saving " + key + ": " + path + " is not valid JSON.");
            return false;
        }

        const parts = String(key).split(".");
        const updated = JSON.parse(JSON.stringify(values));
        const chain = [updated];

        for (let index = 0; index < parts.length - 1; index++) {
            const node = chain[index];

            if (node[parts[index]] === null || typeof node[parts[index]] !== "object" || Array.isArray(node[parts[index]]))
                node[parts[index]] = {};

            chain.push(node[parts[index]]);
        }

        if (makeValue) {
            chain[chain.length - 1][parts[parts.length - 1]] = makeValue();
        } else {
            delete chain[chain.length - 1][parts[parts.length - 1]];

            for (let index = chain.length - 1; index > 0 && Object.keys(chain[index]).length === 0; index--)
                delete chain[index - 1][parts[index - 1]];
        }

        const text = JSON.stringify(updated, null, 4) + "\n";

        lastText = text;
        values = updated;
        file.setText(text);
        return true;
    }

    function applyText(text) {
        // Our own write coming back through the watcher.
        if (text === lastText)
            return;

        let parsed = null;

        try {
            parsed = JSON.parse(text);
        } catch (error) {
            parsed = null;
        }

        if (parsed === null || typeof parsed !== "object" || Array.isArray(parsed)) {
            lastText = text;
            fileBroken = true;
            warn(path + " is not a valid JSON object. Keeping the last good settings.");
            return;
        }

        lastText = text;
        fileBroken = false;
        values = parsed;
    }

    function warn(message) {
        if (log)
            log.warn(message);
        else
            console.warn(message);
    }
}
