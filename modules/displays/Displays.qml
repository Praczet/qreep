import QtQuick
import Quickshell
import Quickshell.Io

// Displays controller: IPC, open state, the service, and lazy surfaces.
Scope {
    id: rootDisplays

    required property QtObject theme
    property bool open: false
    // "window" (the default) or "page" (full screen); Ctrl+Enter swaps and remembers.
    readonly property string mode: theme.modules.displays.mode
    readonly property alias service: displaysService

    DisplaysService {
        id: displaysService

        theme: rootDisplays.theme
    }

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-displays"

        function toggle() {
            rootDisplays.toggle();
        }

        function showMe() {
            rootDisplays.show();
        }

        function hideMe() {
            rootDisplays.hide();
        }

        function toggleMode() {
            rootDisplays.toggleMode();
        }

        function refresh() {
            displaysService.refresh();
        }

        // A profile for the connected screens, by name, or "built-in".
        function activate(name: string): string {
            return displaysService.activateProfile(name);
        }

        function next(): string {
            return displaysService.nextProfile();
        }

        function orbitProfiles(): string {
            return displaysService.orbitProfiles();
        }

        // Show the big name card on one monitor, by port name.
        function identify(name: string) {
            displaysService.identify(name);
        }

        // The way out of the countdown if the mouse is having a bad day.
        function keep() {
            displaysService.keep();
        }

        function revert() {
            displaysService.revert();
        }

        function state(): string {
            return "open=" + rootDisplays.open
                + " mode=" + rootDisplays.mode
                + " monitors=" + displaysService.monitors.map(monitor => monitor.name + (monitor.enabled ? "" : "(off)")).join(",")
                + " dirty=" + displaysService.dirty
                + " confirming=" + displaysService.confirming
                + " profile=" + (displaysService.activeLayout ? displaysService.activeLayout.name : (displaysService.profile || "-") + " (built-in)")
                + " saved=" + displaysService.scopeLayouts.length
                + " error=" + (displaysService.errorText || "-");
        }
    }

    LazyLoader {
        active: rootDisplays.open && rootDisplays.mode === "window"

        DisplaysWindow {
            theme: rootDisplays.theme
            service: displaysService

            onModeToggleRequested: rootDisplays.toggleMode()
            onCloseRequested: rootDisplays.hide()
        }
    }

    LazyLoader {
        active: rootDisplays.mode === "page" && (rootDisplays.open || closeTimer.running)

        DisplaysPanel {
            theme: rootDisplays.theme
            service: displaysService
            panelOpen: rootDisplays.open

            onModeToggleRequested: rootDisplays.toggleMode()
            onCloseRequested: rootDisplays.hide()
        }
    }

    // Keeps the full-screen page alive while it leaves.
    Timer {
        id: closeTimer

        interval: rootDisplays.theme.modules.displays.exitDuration + 40
    }

    // The page steps aside for the countdown: you judge a layout by your desktop,
    // and the screen the page is on may be the one that just went away.
    Connections {
        target: displaysService

        function onConfirmingChanged() {
            if (displaysService.confirming && rootDisplays.mode === "page")
                rootDisplays.hide();
        }
    }

    LazyLoader {
        active: displaysService.confirming

        DisplaysConfirm {
            theme: rootDisplays.theme
            service: displaysService
        }
    }

    LazyLoader {
        active: displaysService.identifyName.length > 0

        DisplaysIdentify {
            theme: rootDisplays.theme
            service: displaysService
        }
    }

    function show() {
        // The page would cover the question the countdown is asking.
        if (displaysService.confirming && mode === "page")
            return;

        // Opened fresh, it starts from reality, not yesterday's draft.
        if (!open && !displaysService.confirming)
            displaysService.draft = [];

        displaysService.refresh();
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

    // Window is the default, so going back to it drops the key. The draft lives in
    // the service, so unsaved changes survive the swap.
    function toggleMode() {
        if (displaysService.confirming)
            return;

        closeTimer.stop();
        if (mode === "window")
            theme.config.set("displays.mode", "page");
        else
            theme.config.unset("displays.mode");
    }
}
