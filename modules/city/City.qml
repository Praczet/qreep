import QtQuick
import Quickshell
import Quickshell.Io

// What goes on in the city on the wallpaper, and why it looks like that. The controller:
// IPC, the page or the window, and the service, which is quiet while nothing is open.
Scope {
    id: rootCity

    required property QtObject theme
    property bool open: false
    // "page" (full screen, the default) or "window"; Ctrl+Enter swaps and remembers.
    readonly property string mode: theme.config.choice("city.mode", "page", ["page", "window"])
    readonly property bool panelLoaded: mode === "page" && (open || closeTimer.running)

    CityService {
        id: cityService

        active: rootCity.open
    }

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-city"

        function toggle() {
            rootCity.toggle();
        }

        function showMe() {
            rootCity.show();
        }

        function hideMe() {
            rootCity.hide();
        }

        function refresh() {
            rootCity.refresh();
        }

        function toggleMode() {
            rootCity.toggleMode();
        }

        function toggleLook() {
            rootCity.toggleLook();
        }
    }

    LazyLoader {
        active: rootCity.open && rootCity.mode === "window"

        CityWindow {
            theme: rootCity.theme
            service: cityService

            onModeToggleRequested: rootCity.toggleMode()
            onLookToggleRequested: rootCity.toggleLook()
            onCloseRequested: rootCity.hide()
        }
    }

    LazyLoader {
        active: rootCity.panelLoaded

        CityPanel {
            theme: rootCity.theme
            service: cityService
            panelOpen: rootCity.open

            onModeToggleRequested: rootCity.toggleMode()
            onLookToggleRequested: rootCity.toggleLook()
            onCloseRequested: rootCity.hide()
        }
    }

    Timer {
        id: closeTimer

        interval: rootCity.theme.modules.city.exitDuration + 40
        repeat: false
    }

    function show() {
        closeTimer.stop();
        open = true;
        refresh();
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

    function toggleMode() {
        closeTimer.stop();
        theme.config.set("city.mode", mode === "page" ? "window" : "page");
    }

    // Cards or old green screens, all of them at once.
    function toggleLook() {
        theme.config.set("city.look", theme.modules.city.look === "crt" ? "cards" : "crt");
    }

    // Closed, there is nobody to read the answer.
    function refresh() {
        if (open)
            cityService.refresh();
    }
}
