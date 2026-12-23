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
    // "window" (the default) or "page" (full screen); Ctrl+Enter swaps and remembers.
    readonly property string mode: theme.modules.qyuiLook.mode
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

        function toggleMode() {
            rootQyui.toggleMode();
        }
    }

    LazyLoader {
        active: rootQyui.open && rootQyui.mode === "window"

        QyuiWindow {
            theme: rootQyui.theme
            bar: rootQyui.bar
            schedule: rootQyui.scheduleModule
            currentPage: rootQyui.page

            onPageRequested: page => rootQyui.page = page
            onModeToggleRequested: rootQyui.toggleMode()
            onCloseRequested: rootQyui.hide()
        }
    }

    LazyLoader {
        active: rootQyui.mode === "page" && (rootQyui.open || closeTimer.running)

        QyuiPanel {
            theme: rootQyui.theme
            bar: rootQyui.bar
            schedule: rootQyui.scheduleModule
            currentPage: rootQyui.page
            panelOpen: rootQyui.open

            onPageRequested: page => rootQyui.page = page
            onModeToggleRequested: rootQyui.toggleMode()
            onCloseRequested: rootQyui.hide()
        }
    }

    // Keeps the full-screen page alive while it leaves.
    Timer {
        id: closeTimer

        interval: rootQyui.theme.modules.qyuiLook.exitDuration + 40
    }

    function show() {
        closeTimer.stop();
        open = true;
    }

    function hide() {
        if (!open)
            return;

        closeTimer.restart();
        open = false;
    }

    function toggle() {
        if (open)
            hide();
        else
            show();
    }

    // Window is the default, so going back to it drops the key.
    function toggleMode() {
        closeTimer.stop();
        if (mode === "window")
            theme.config.set("qyui.mode", "page");
        else
            theme.config.unset("qyui.mode");
    }
}
