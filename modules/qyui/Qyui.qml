import QtQuick
import Quickshell
import Quickshell.Io

// QyUI: the settings window. It owns no settings. It reads and changes them through
// the same services and settings.json everything else uses, so a change here and a
// change over IPC or by hand are the same change.
Scope {
    id: rootQyui

    required property QtObject theme
    // Null for a moment while the bar is being rebuilt.
    property var bar: null
    // The Schedule module, for the Schedule page. Named apart from `schedule`
    // so shell.qml can pass its `schedule` without binding to itself.
    property var scheduleModule: null
    property bool open: false
    // Stays put between openings, so closing the window does not lose your place.
    property string page: "bar"

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-qyui"

        function toggle() {
            rootQyui.toggle();
        }

        function showMe() {
            rootQyui.show();
        }

        function hideMe() {
            rootQyui.hide();
        }

        function showPage(page: string) {
            rootQyui.page = page;
            rootQyui.show();
        }
    }

    LazyLoader {
        active: rootQyui.open

        QyuiPanel {
            theme: rootQyui.theme
            bar: rootQyui.bar
            schedule: rootQyui.scheduleModule
            currentPage: rootQyui.page

            onPageRequested: page => rootQyui.page = page
            onCloseRequested: rootQyui.hide()
        }
    }

    function show() {
        open = true;
    }

    function hide() {
        open = false;
    }

    function toggle() {
        open = !open;
    }
}
