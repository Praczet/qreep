import QtQuick
import Quickshell

Scope {
    id: rootPower

    required property QtObject theme
    required property QtObject log
    property bool open: false
    // The shape, chosen when it opens: `qreep-power toggleFullscreen` or the sidebar.
    property bool fullscreen: false
    // Stays true while the panel plays its way out, so it is not destroyed mid-motion.
    property bool loaded: false
    readonly property alias service: powerService

    PowerService {
        id: powerService

        log: rootPower.log
    }

    LazyLoader {
        id: panelLoader

        active: rootPower.loaded

        PowerPanel {
            theme: rootPower.theme
            service: powerService
            fullscreen: rootPower.fullscreen
            open: rootPower.open

            onActionRequested: action => powerService.request(action)
            onCloseRequested: rootPower.hide()
        }
    }

    Timer {
        id: closeTimer

        interval: rootPower.theme.modules.bar.power.exitDuration + 40
        onTriggered: {
            if (!rootPower.open)
                rootPower.loaded = false;
        }
    }

    Connections {
        target: powerService

        function onToggleRequested() {
            rootPower.toggle();
        }
    }

    function show() {
        // A panel still leaving in the other shape goes at once; the new one starts fresh.
        if (loaded && fullscreen !== powerService.isFullscreen)
            loaded = false;
        closeTimer.stop();
        fullscreen = powerService.isFullscreen;
        loaded = true;
        open = true;
    }

    // The timer first: with `open` cleared before it, the loader could drop the panel
    // before its exit has played.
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
}
