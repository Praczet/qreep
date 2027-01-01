import QtQuick
import Quickshell
import Quickshell.Io

// The diagrams of a Markdown file, to look at. The writing stays in the editor.
Scope {
    id: rootByMySoul

    required property QtObject theme
    property bool open: false
    readonly property alias service: soulService
    readonly property bool coded: theme.config.choice("bymysoul.code", "off", ["off", "on"]) === "on"

    // The same file on bymymind's map. shell.qml connects the two.
    signal mapRequested(string path)

    ByMySoulTheme {
        id: soulTheme

        qreep: rootByMySoul.theme
    }

    ByMySoulService {
        id: soulService
    }

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-bymysoul"

        function toggle() {
            if (rootByMySoul.open)
                rootByMySoul.hide();
            else
                rootByMySoul.show();
        }

        function showMe() {
            rootByMySoul.show();
        }

        function hideMe() {
            rootByMySoul.hide();
        }

        // `path` is absolute.
        function read(path: string) {
            soulService.load(path, {}, rootByMySoul.appear);
        }
    }

    LazyLoader {
        active: rootByMySoul.open || closeTimer.running

        ByMySoulPanel {
            theme: rootByMySoul.theme
            st: soulTheme
            service: soulService
            panelOpen: rootByMySoul.open
            coded: rootByMySoul.coded

            onCloseRequested: rootByMySoul.hide()
            onCodedPicked: coded => {
                if (coded)
                    rootByMySoul.theme.config.set("bymysoul.code", "on");
                else
                    rootByMySoul.theme.config.unset("bymysoul.code");
            }
            onEditRequested: rootByMySoul.edit()
            onMapRequested: rootByMySoul.mapRequested(soulService.file.path)
        }
    }

    // Keeps the page alive while it leaves.
    Timer {
        id: closeTimer

        interval: soulTheme.exitDuration + 40
    }

    // The page steps aside for the editor and comes back when you close it.
    Process {
        id: editor

        onExited: soulService.reload(rootByMySoul.appear)
    }

    function edit() {
        if (!soulService.file || editor.running)
            return;
        const diagram = soulService.file.diagrams[soulService.at];
        // On the first line inside the block; nvim counts from 1.
        editor.command = theme.terminalCommand(["nvim", "+" + (diagram ? diagram.line + 2 : 1), soulService.file.path]);
        hide();
        editor.running = true;
    }

    function appear() {
        closeTimer.stop();
        open = true;
    }

    // The last file of this session, read again; it may have changed. The first time: the guide.
    function show() {
        if (soulService.file)
            soulService.reload(appear);
        else
            soulService.load(soulService.guide, {}, appear);
    }

    function hide() {
        if (!open)
            return;
        closeTimer.restart();
        open = false;
    }
}
