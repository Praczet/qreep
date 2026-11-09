import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// q-hablo: the language game from docs/q-hablo.md. So far one task (look,
// cover, write) over a fixture pack. No Mox, no Vibe, no progress saved.
Scope {
    id: rootHablo

    required property QtObject theme
    property bool open: false
    // Not saved yet, like everything else here.
    property string interfaceLanguage: "fr"
    readonly property bool panelLoaded: open || closeTimer.running
    readonly property alias service: habloService

    HabloService {
        id: habloService
    }

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-hablo"

        function toggle() {
            rootHablo.toggle();
        }

        function showMe() {
            rootHablo.show();
        }

        function hideMe() {
            rootHablo.hide();
        }

        function setInterface(language: string): string {
            if (language !== "fr" && language !== "en")
                return "unknown language: " + language;

            rootHablo.interfaceLanguage = language;
            return language;
        }
    }

    LazyLoader {
        active: rootHablo.panelLoaded

        HabloPanel {
            screen: rootHablo.screenForFocusedMonitor()
            theme: rootHablo.theme
            service: habloService
            panelOpen: rootHablo.open
            interfaceLanguage: rootHablo.interfaceLanguage

            onCloseRequested: rootHablo.hide()
            onInterfaceToggled: rootHablo.interfaceLanguage = rootHablo.interfaceLanguage === "fr" ? "en" : "fr"
        }
    }

    Timer {
        id: closeTimer

        interval: rootHablo.theme.modules.hablo.animationDuration + 40
        repeat: false
    }

    function screenForFocusedMonitor() {
        const monitor = Hyprland.focusedMonitor;

        if (monitor) {
            for (let index = 0; index < Quickshell.screens.length; index++) {
                const candidate = Quickshell.screens[index];

                if (candidate && candidate.name === monitor.name)
                    return candidate;
            }
        }

        return Quickshell.screens.length > 0 ? Quickshell.screens[0] : null;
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
        open ? hide() : show();
    }
}
