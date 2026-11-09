import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// q-hablo: the language game from docs/q-hablo.md. So far two tasks (hangman,
// look-cover-write) over a fixture pack. Attempts are logged, Mox comments
// through Fovara when it answers. No Vibe yet.
Scope {
    id: rootHablo

    required property QtObject theme
    property bool open: false
    // Not saved yet, like everything else here.
    property string interfaceLanguage: "fr"
    // hangman | cover
    property string task: "hangman"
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

        function play(task: string): string {
            if (task !== "hangman" && task !== "cover")
                return "unknown task: " + task;

            rootHablo.task = task;
            rootHablo.show();
            return task;
        }

        function setLevel(level: string): string {
            if (["easy", "normal", "hard", "extreme"].indexOf(level) < 0)
                return "unknown level: " + level;

            habloService.hangmanLevel = level;
            return level;
        }

        function setScene(scene: string): string {
            if (scene !== "random" && habloService.sceneIds.indexOf(scene) < 0)
                return "unknown scene: " + scene;

            habloService.sceneChoice = scene;
            if (scene !== "random")
                habloService.hangmanScene = scene;
            return scene;
        }

        function setInterface(language: string): string {
            if (language !== "fr" && language !== "en")
                return "unknown language: " + language;

            rootHablo.interfaceLanguage = language;
            return language;
        }
    }

    LazyLoader {
        active: rootHablo.panelLoaded && rootHablo.task === "hangman"

        HabloHangmanPanel {
            screen: rootHablo.screenForFocusedMonitor()
            theme: rootHablo.theme
            service: habloService
            panelOpen: rootHablo.open
            interfaceLanguage: rootHablo.interfaceLanguage

            onCloseRequested: rootHablo.hide()
            onInterfaceToggled: rootHablo.interfaceLanguage = rootHablo.interfaceLanguage === "fr" ? "en" : "fr"
        }
    }

    LazyLoader {
        active: rootHablo.panelLoaded && rootHablo.task === "cover"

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
