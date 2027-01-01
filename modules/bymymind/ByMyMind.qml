import QtQuick
import Quickshell
import Quickshell.Io

// Any Markdown file as a mind map, to look at. The writing stays in the editor.
Scope {
    id: rootByMyMind

    required property QtObject theme
    property bool open: false
    readonly property alias service: mindService
    // Runs what Ctrl+O picks. shell.qml sets it.
    property QtObject kipController: null
    // Its name in KipTheme.markdownOpeners.
    readonly property string openerId: "bymymind"

    // Before it closes for another program. `comesBack`: only until the editor is closed.
    signal left(bool comesBack)

    readonly property bool numbered: theme.config.choice("bymymind.numbers", "off", ["off", "on"]) === "on"
    // One choice for every diagram, here and in bymysoul.
    readonly property bool coded: theme.config.choice("bymysoul.code", "off", ["off", "on"]) === "on"

    // The same file on bymyheart's drum. shell.qml connects the two.
    signal readRequested(string path, var place)

    ByMyMindTheme {
        id: mindTheme

        qreep: rootByMyMind.theme
    }

    ByMyMindService {
        id: mindService
    }

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-bymymind"

        function toggle() {
            if (rootByMyMind.open)
                rootByMyMind.hide();
            else
                rootByMyMind.show();
        }

        function showMe() {
            rootByMyMind.show();
        }

        function hideMe() {
            rootByMyMind.hide();
        }

        // `path` is absolute.
        function read(path: string) {
            mindService.load(path, {}, rootByMyMind.appear);
        }
    }

    LazyLoader {
        active: rootByMyMind.open || closeTimer.running

        ByMyMindPanel {
            theme: rootByMyMind.theme
            st: mindTheme
            service: mindService
            panelOpen: rootByMyMind.open
            numbered: rootByMyMind.numbered
            coded: rootByMyMind.coded

            onCloseRequested: rootByMyMind.hide()
            onNumberedPicked: numbered => {
                if (numbered)
                    rootByMyMind.theme.config.set("bymymind.numbers", "on");
                else
                    rootByMyMind.theme.config.unset("bymymind.numbers");
            }
            onCodedPicked: coded => {
                if (coded)
                    rootByMyMind.theme.config.set("bymysoul.code", "on");
                else
                    rootByMyMind.theme.config.unset("bymysoul.code");
            }
            onOpenRequested: option => rootByMyMind.openWith(option)
            onBackRequested: mindService.back()
            onEditRequested: rootByMyMind.edit()
            onReadRequested: place => rootByMyMind.readRequested(mindService.map.path, place)
            onLinked: target => {
                if (target.startsWith("map:"))
                    mindService.follow(target.slice(4));
                else if (Qt.openUrlExternally(target)) {
                    rootByMyMind.left(false);
                    rootByMyMind.hide();
                } else
                    mindService.error = "Nothing on this machine opens " + target;
            }
        }
    }

    // Keeps the page alive while it leaves.
    Timer {
        id: closeTimer

        interval: mindTheme.exitDuration + 40
    }

    // The page steps aside for the editor and comes back when you close it.
    Process {
        id: editor

        onExited: mindService.reload(rootByMyMind.appear)
    }

    function edit() {
        if (!mindService.map || editor.running)
            return;
        editor.command = theme.terminalCommand(["nvim", mindService.map.path]);
        left(true);
        hide();
        editor.running = true;
    }

    // KIP knows how to run each opener, and what Logseq calls a page.
    function openWith(option) {
        const path = mindService.map.path;

        if (option.id !== "bymyheart")
            left(false);
        hide();
        kipController.runAction({ absolutePath: path, path: path, file: path.replace(/^.*\//, "") }, option);
    }

    // From another page, at the place you were at. `then` runs when the map is there.
    function openAt(path, spot, then) {
        const same = mindService.map && mindService.map.path === path;

        mindService.load(path, Object.assign(same ? Object.assign(mindService.place(), { trail: mindService.trail }) : {}, { wanted: spot }), () => {
            appear();
            then();
        });
    }

    function appear() {
        closeTimer.stop();
        open = true;
    }

    // The last map of this session, read again; it may have changed. The first time: the guide.
    function show() {
        if (mindService.map)
            mindService.reload(appear);
        else
            mindService.load(mindService.guide, {}, appear);
    }

    function hide() {
        if (!open)
            return;
        closeTimer.restart();
        open = false;
    }
}
