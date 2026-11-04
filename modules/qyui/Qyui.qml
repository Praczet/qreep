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
    property bool open: false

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
    }

    LazyLoader {
        active: rootQyui.open

        QyuiPanel {
            theme: rootQyui.theme
            bar: rootQyui.bar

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
