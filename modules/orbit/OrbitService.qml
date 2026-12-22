import QtQuick
import Quickshell
import Quickshell.Io

// Loads one Orbit JSON file and any files it pulls in through itemsSource,
// runs any itemsFrom commands for their children, tracks where you are in the
// tree, and runs the chosen node. Only reads the files; writes nothing.
Scope {
    id: rootOrbitService

    required property QtObject theme

    readonly property QtObject ot: theme.modules.orbit
    readonly property string home: Quickshell.env("HOME")

    property string fileName: ""
    property string error: ""
    // The file showWith asked for, and every file read so far, by path:
    // { value } when it parsed, { error } when it did not.
    property string rootPath: ""
    property var files: ({})
    // One watching FileView per path.
    property var fileViews: ({})
    // What each `doc` can be opened with, by path, and who is asking.
    property var docs: ({})
    property var docInspectors: ({})
    // What each itemsFrom printed, by its JSON spec: { items } or { error }.
    property var feeds: ({})
    property var feedRunners: ({})
    // Normalised tree: { id, name, text, iconSource, iconFill, iconZoom, key, app, exec, ipc, items }.
    property var root: null
    // Every node of the tree, flat. The panel keeps one circle alive per node.
    property var nodes: []
    // Nodes above the current one: [{ node, selectedIndex }].
    property var trail: []
    property var current: null
    property int selectedIndex: -1
    // Letters typed so far, while they still match more than one node.
    property string typed: ""
    // F1. Kept here so it survives closing and reopening while tuning a menu.
    property bool debugOpen: false

    readonly property var items: current ? current.items : []
    readonly property var selectedNode: selectedIndex >= 0 && selectedIndex < items.length ? items[selectedIndex] : null
    readonly property var matchedIndexes: typed.length > 0 ? matches(typed) : []
    // A failed itemsSource breaks only its own node, so it shows on that node.
    readonly property string problem: error || (selectedNode && selectedNode.sourceError) || (current && current.sourceError) || ""

    signal closeRequested

    readonly property Component fileViewComponent: Component {
        FileView {
            watchChanges: true
            preload: true

            onFileChanged: reload()
            onLoaded: rootOrbitService.fileLoaded(path, text())
            onLoadFailed: loadError => rootOrbitService.fileFailed(path, loadError === FileViewError.FileNotFound ? "No file at " + path : "Could not read " + path)
        }
    }

    readonly property Component feedComponent: Component {
        OrbitFeed {
            onAnswered: (key, resultJson) => rootOrbitService.feedAnswered(key, JSON.parse(resultJson))
        }
    }

    readonly property Component docInspectorComponent: Component {
        OrbitDocInspector {
            onAnswered: (path, info) => rootOrbitService.docAnswered(path, info)
        }
    }

    // A node's `delay`: Orbit is already closing, so what runs next can see the
    // screen without it. Lives here because the panel is gone by then.
    Timer {
        id: delayTimer

        property var pending: null

        repeat: false
        onTriggered: pending()
    }

    Process {
        id: launcher

        workingDirectory: rootOrbitService.home
    }

    // "mox" -> <configDir>/mox.json; an absolute path is used as it is.
    function load(name) {
        fileName = name;
        error = "";
        setTree(null);
        for (const path in fileViews)
            fileViews[path].destroy();
        fileViews = {};
        files = {};
        for (const path in docInspectors)
            docInspectors[path].destroy();
        docInspectors = {};
        docs = {};
        for (const key in feedRunners) {
            if (feedRunners[key])
                feedRunners[key].destroy();
        }
        feedRunners = {};
        feeds = {};
        rootPath = pathFor(name);
        watchFile(rootPath);
    }

    function watchFile(path) {
        const views = Object.assign({}, fileViews);

        views[path] = fileViewComponent.createObject(rootOrbitService, {
            path: path
        });
        fileViews = views;
    }

    function pathFor(name) {
        const expanded = expand(name);

        if (expanded.startsWith("/"))
            return expanded;
        return ot.configDir + "/" + (expanded.endsWith(".json") ? expanded : expanded + ".json");
    }

    function expand(value) {
        const text = String(value);

        return text === "~" || text.startsWith("~/") ? home + text.slice(1) : text;
    }

    function inspectDoc(path) {
        const inspectors = Object.assign({}, docInspectors);

        inspectors[path] = docInspectorComponent.createObject(rootOrbitService, {
            path: path
        });
        docInspectors = inspectors;
    }

    function docAnswered(path, info) {
        const known = Object.assign({}, docs);

        known[path] = info;
        docs = known;
        rebuild();
    }

    // itemsFrom takes the same words as an action: exec runs a program, ipc
    // calls this Qreep. Anything else is answered with an error at once.
    function startFeed(key, spec) {
        const runners = Object.assign({}, feedRunners);
        const command = spec && Array.isArray(spec.exec) && spec.exec.length > 0 ? spec.exec.map(arg => expand(arg)) : spec && Array.isArray(spec.ipc) && spec.ipc.length > 0 ? ["quickshell", "ipc", "--pid", String(Quickshell.processId), "call"].concat(spec.ipc.map(arg => String(arg))) : null;

        if (!command) {
            runners[key] = null;
            feedRunners = runners;
            Qt.callLater(() => feedAnswered(key, {
                    error: "itemsFrom needs a non-empty exec or ipc array"
                }));
            return;
        }

        runners[key] = feedComponent.createObject(rootOrbitService, {
            key: key,
            command: command,
            workingDirectory: home,
            timeout: ot.feedTimeout
        });
        feedRunners = runners;
    }

    function feedAnswered(key, result) {
        const known = Object.assign({}, feeds);

        known[key] = result;
        feeds = known;
        rebuild();
    }

    function fileLoaded(path, text) {
        storeFile(path, parseFile(path, text));
    }

    function fileFailed(path, message) {
        storeFile(path, {
            error: message
        });
    }

    function storeFile(path, result) {
        const known = Object.assign({}, files);

        known[path] = result;
        files = known;
        rebuild();
    }

    function parseFile(path, text) {
        let parsed = null;

        try {
            parsed = JSON.parse(text);
        } catch (parseError) {
            return {
                error: path + ": " + parseError.message
            };
        }
        if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
            return {
                error: path + ": the top level must be one node"
            };
        }
        return {
            value: parsed
        };
    }

    // Walk the tree with what is known so far. A source or doc nobody has asked
    // about yet goes on the list and the walk is thrown away; each answer comes
    // back here, so the tree appears once, complete.
    function rebuild() {
        const file = files[rootPath];

        if (!file)
            return;
        if (file.error) {
            setTree(null);
            error = file.error;
            return;
        }

        const missing = {
            files: {},
            docs: {},
            feeds: {}
        };
        const tree = normalize(file.value, "root", [rootPath], missing);
        const filePaths = Object.keys(missing.files);
        const docPaths = Object.keys(missing.docs);
        const feedKeys = Object.keys(missing.feeds);

        if (filePaths.length > 0 || docPaths.length > 0 || feedKeys.length > 0) {
            filePaths.filter(path => !fileViews[path]).forEach(path => watchFile(path));
            docPaths.filter(path => !docInspectors[path]).forEach(path => inspectDoc(path));
            feedKeys.filter(key => !(key in feedRunners)).forEach(key => startFeed(key, missing.feeds[key]));
            return;
        }

        error = "";
        setTree(tree);
    }

    // What an itemsSource points at: { node, chain } to use, { error } when it
    // cannot be used, or nothing yet while the file is still being read.
    function readSource(source, chain, missing) {
        const path = pathFor(source);

        if (chain.indexOf(path) >= 0)
            return {
                error: "itemsSource loop: " + chain.concat([path]).join(" -> ")
            };

        const file = files[path];

        if (!file) {
            missing.files[path] = true;
            return {};
        }
        if (file.error)
            return {
                error: file.error
            };
        return {
            node: file.value,
            chain: chain.concat([path])
        };
    }

    // The circles a `doc` opens into: every app that can open it, default first,
    // then KIP's file actions. Text gets the editor first, the way Places does.
    function docItems(path, info) {
        const kt = theme.modules.kip;
        const values = {
            path: path,
            line: "1",
            dir: path.replace(/\/[^\/]*$/, "") || "/"
        };
        const fill = command => command.map(part => String(part).replace(/\{(\w+)\}/g, (match, key) => values[key] !== undefined ? values[key] : match));
        const fromAction = action => ({
            name: action.label,
            icon: ot.docActionIcons[action.id] || "",
            exec: fill(action.command),
            fromDoc: true
        });
        const apps = info.apps.map(app => ({
            name: app.name,
            icon: app.icon,
            exec: ["gio", "launch", app.desktopFile, path],
            fromDoc: true
        }));
        const open = kt.fileActions.filter(action => action.id === "open").map(fromAction);
        const vivify = /\.md$/i.test(path) ? kt.markdownOpeners.filter(opener => opener.id === "vivify").map(fromAction) : [];
        const actions = kt.fileActions.filter(action => action.id !== "open").map(fromAction);
        const openers = apps.length > 0 ? apps : open;

        return /^text\//.test(info.mime) ? vivify.concat(actions, openers) : openers.concat(vivify, actions);
    }

    function setTree(tree) {
        root = tree;
        nodes = tree ? flatten(tree) : [];
        trail = [];
        current = tree;
        selectedIndex = tree && tree.items.length > 0 ? 0 : -1;
        typed = "";
    }

    function flatten(node) {
        return node.items.reduce((list, child) => list.concat(flatten(child)), [node]);
    }

    function normalize(raw, id, chain, missing) {
        const node = raw && typeof raw === "object" ? raw : {};
        const entry = node.app ? appEntry(node.app) : null;
        const source = node.itemsSource ? readSource(node.itemsSource, chain, missing) : {};
        const sourced = source.node || {};
        const docPath = node.doc ? expand(node.doc) : "";
        const docInfo = docPath ? docs[docPath] : null;

        if (docPath && !docInfo)
            missing.docs[docPath] = true;

        // A feed's own children never get to run another feed.
        const feedKey = node.itemsFrom && node.fromFeed !== true ? JSON.stringify(node.itemsFrom) : "";
        const feed = feedKey ? feeds[feedKey] : null;

        if (feedKey && !feed)
            missing.feeds[feedKey] = node.itemsFrom;

        const name = String(node.name || (entry && entry.name) || sourced.name || node.text || (docPath && docPath.replace(/^.*\//, "")) || "?");
        const own = (Array.isArray(node.items) ? node.items : []).map(child => ({
            raw: child,
            chain: chain
        }));
        const pulled = (Array.isArray(sourced.items) ? sourced.items : []).map(child => ({
            raw: child,
            chain: source.chain
        }));

        const generated = (docInfo && !docInfo.error ? docItems(docPath, docInfo) : []).map(child => ({
            raw: child,
            chain: chain
        }));
        const fed = (feed && !feed.error ? feed.items : []).map(child => ({
            raw: child,
            chain: chain
        }));

        return {
            id: id,
            name: name,
            text: String(node.text || name.charAt(0).toUpperCase() + name.slice(1, 2)),
            iconSource: iconSource(node.icon || (entry && entry.icon) || sourced.icon || ""),
            // Follows the icon: a node borrowing its picture borrows this too.
            iconFill: node.icon || entry ? node.iconFill === true : sourced.iconFill === true,
            iconZoom: Math.max(1, Number(node.icon || entry ? node.iconZoom : sourced.iconZoom) || 1),
            key: String(node.key || "").toLowerCase(),
            app: node.app ? String(node.app) : "",
            exec: node.exec || null,
            ipc: node.ipc || null,
            delay: Math.max(0, Number(node.delay) || 0),
            source: chain[chain.length - 1],
            itemsSourcePath: node.itemsSource ? pathFor(node.itemsSource) : "",
            docPath: docPath,
            fromDoc: node.fromDoc === true,
            fromFeed: node.fromFeed === true,
            itemsFrom: feedKey,
            // The current choice among its siblings: an output, a mode.
            active: node.active === true,
            sourceError: source.error || (docInfo && docInfo.error) || (feed && feed.error) || "",
            items: own.concat(pulled, generated, fed).map((child, index) => normalize(child.raw, id + "/" + index, child.chain, missing))
        };
    }

    function appEntry(id) {
        return DesktopEntries.byId(id) || DesktopEntries.heuristicLookup(id) || null;
    }

    function iconSource(icon) {
        const value = expand(icon);

        if (value.length === 0)
            return "";
        return value.startsWith("/") ? "file://" + value : Quickshell.iconPath(value, true);
    }

    // --- navigation -------------------------------------------------------

    // Tab and Shift+Tab. While typed letters leave a few planets, it goes round those
    // only, in ring order, and keeps the letters; otherwise round the whole ring.
    function cycle(step) {
        if (items.length === 0)
            return;
        error = "";

        const left = matchedIndexes.slice().sort((a, b) => a - b);

        if (left.length > 1) {
            const at = left.indexOf(selectedIndex);
            const next = at < 0 ? (step > 0 ? 0 : left.length - 1) : (at + step + left.length) % left.length;

            selectedIndex = left[next];
            return;
        }
        typed = "";
        selectedIndex = (selectedIndex + step + items.length) % items.length;
    }

    function enter(index) {
        trail = trail.concat([{
            node: current,
            selectedIndex: index
        }]);
        current = items[index];
        selectedIndex = current.items.length > 0 ? 0 : -1;
        typed = "";
        error = "";
    }

    // False at the root, so the panel knows Esc should close instead.
    function goUp() {
        if (trail.length === 0)
            return false;

        const last = trail[trail.length - 1];

        trail = trail.slice(0, -1);
        current = last.node;
        selectedIndex = last.selectedIndex;
        typed = "";
        error = "";
        return true;
    }

    function goUpLevels(count) {
        for (let level = 0; level < count; level++)
            goUp();
    }

    function clearTyped() {
        if (typed.length === 0)
            return false;
        typed = "";
        return true;
    }

    // Indexes of the nodes answering to these letters: every node whose name or
    // circle label starts with them, and the node whose pinned key they are.
    // The pinned one comes first, so it is the one selected, but it does not hide
    // the others: "d" leaves Docs, Downloads and DBeaver, with Docs (key d) chosen,
    // and "dow" goes to Downloads. What you read is what narrows.
    function matches(letters) {
        const list = items;
        const indexes = list.map((node, index) => index);
        const pinned = indexes.filter(index => list[index].key === letters);
        const named = indexes.filter(index => pinned.indexOf(index) < 0 && (list[index].text.toLowerCase().startsWith(letters) || String(list[index].name || "").toLowerCase().startsWith(letters)));

        return pinned.concat(named);
    }

    function isDimmed(index) {
        return typed.length > 0 && matchedIndexes.indexOf(index) < 0;
    }

    // One match left: go inside it, or run it when it has nothing inside.
    // Several left: select the first and wait for the next letter.
    function typeLetter(letter) {
        error = "";

        let letters = typed + letter;
        let found = matches(letters);

        if (found.length === 0 && typed.length > 0) {
            letters = letter;
            found = matches(letters);
        }
        if (found.length === 0) {
            typed = "";
            return;
        }

        selectedIndex = found[0];
        if (found.length > 1) {
            typed = letters;
            return;
        }

        typed = "";
        if (items[found[0]].items.length > 0)
            enter(found[0]);
        else
            activate(found[0]);
    }

    // Enter and click: run the node's action, or go inside when it has none.
    // A node with neither just stays selected, which is how diagrams work.
    function activate(index) {
        const node = items[index];

        if (!node)
            return;

        typed = "";
        error = "";
        selectedIndex = index;
        if (node.app || node.exec || node.ipc) {
            if (run(node))
                closeRequested();
        } else if (node.items.length > 0) {
            enter(index);
        }
    }

    function detailOf(node) {
        if (!node)
            return "";
        if (node.app)
            return node.app;
        if (Array.isArray(node.exec))
            return node.exec.join(" ");
        if (Array.isArray(node.ipc))
            return node.ipc.join(" ");
        return node.items.length > 0 ? node.items.length + (node.items.length === 1 ? " item" : " items") : "";
    }

    // --- actions ----------------------------------------------------------

    function run(node) {
        if (node.app)
            return runApp(node, node.delay);

        const field = node.exec ? "exec" : "ipc";
        const args = node[field];

        if (!Array.isArray(args) || args.length === 0) {
            error = node.name + ": " + field + " must be a non-empty array";
            return false;
        }

        const strings = args.map(arg => expand(arg));

        const command = node.exec ? strings : ["quickshell", "ipc", "--pid", String(Quickshell.processId), "call"].concat(strings);

        startLater(node.delay, () => startProcess(command));
        return true;
    }

    function runApp(node, delay) {
        const entry = appEntry(node.app);

        if (!entry) {
            error = node.name + ": no desktop entry for " + node.app;
            return false;
        }
        startLater(delay, () => {
            if (entry.runInTerminal)
                startProcess(theme.terminalCommand(entry.command));
            else
                entry.execute();
        });
        return true;
    }

    function startLater(delay, action) {
        if (delay <= 0) {
            action();
            return;
        }
        delayTimer.pending = action;
        delayTimer.interval = delay;
        delayTimer.restart();
    }

    function startProcess(command) {
        launcher.command = command;
        launcher.startDetached();
    }
}
