import QtQuick
import Quickshell
import Quickshell.Io

// q-hablo: the language game from docs/q-hablo.md. So far hangman, puzzle,
// look-cover-write, definitions, flashcards, a ladder, and the Carnet word list.
// Attempts are logged, Mox comments through Fovara when it answers. No Vibe yet.
Scope {
    id: rootHablo

    required property QtObject theme
    property bool open: false
    // Not saved yet, like everything else here.
    property string interfaceLanguage: "fr"
    // hangman | puzzle | cover | definition | cards | ladder | understand | carnet
    property string task: "hangman"
    readonly property alias service: habloService
    readonly property string mode: theme.modules.hablo.mode

    HabloAudio {
        id: habloAudio

        st: rootHablo.theme.modules.hablo
        config: rootHablo.theme.config
        pack: habloService.pack
    }

    HabloService {
        id: habloService

        audio: habloAudio
        ladderActive: rootHablo.task === "ladder"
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

        function toggleMode() {
            rootHablo.toggleMode();
        }

        function play(task: string): string {
            if (["hangman", "puzzle", "cover", "definition", "cards", "ladder", "understand", "carnet"].indexOf(task) < 0)
                return "unknown task: " + task;

            rootHablo.task = task;
            rootHablo.show();
            return task;
        }

        function setLevel(level: string): string {
            if (["easy", "normal", "hard", "extreme", "auto"].indexOf(level) < 0)
                return "unknown level: " + level;

            habloService.hangmanLevel = level;
            return level;
        }

        function setPuzzleLevel(level: string): string {
            if (["easy", "normal", "hard", "auto"].indexOf(level) < 0)
                return "unknown level: " + level;

            habloService.puzzleLevel = level;
            return level;
        }

        function setDefinitionLevel(level: string): string {
            if (["easy", "normal", "hard", "auto"].indexOf(level) < 0)
                return "unknown level: " + level;

            habloService.definitionLevel = level;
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

    // The game itself. The frames below only hold it, so it outlives a swap.
    LazyLoader {
        id: bodyLoader

        active: rootHablo.open || closeTimer.running

        HabloBody {
            parent: windowLoader.item ? windowLoader.item.slot : pageLoader.item ? pageLoader.item.slot : null
            anchors.fill: parent
            theme: rootHablo.theme
            service: habloService
            task: rootHablo.task
            interfaceLanguage: rootHablo.interfaceLanguage

            onCloseRequested: rootHablo.hide()
            onModeToggleRequested: rootHablo.toggleMode()
            onInterfaceToggled: rootHablo.interfaceLanguage = rootHablo.interfaceLanguage === "fr" ? "en" : "fr"
            onTaskRequested: task => rootHablo.task = task
        }
    }

    LazyLoader {
        id: windowLoader

        active: rootHablo.open && rootHablo.mode === "window"

        HabloWindow {
            theme: rootHablo.theme

            onCloseRequested: rootHablo.hide()
        }
    }

    LazyLoader {
        id: pageLoader

        active: rootHablo.mode === "page" && (rootHablo.open || closeTimer.running)

        HabloPage {
            theme: rootHablo.theme
            panelOpen: rootHablo.open
        }
    }

    // Keeps the full-screen page alive while it leaves.
    Timer {
        id: closeTimer

        interval: rootHablo.theme.modules.qyuiLook.exitDuration + 40
    }

    function show() {
        closeTimer.stop();
        open = true;
    }

    function hide() {
        if (!open)
            return;

        if (mode === "page")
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
            theme.config.set("hablo.mode", "page");
        else
            theme.config.unset("hablo.mode");
    }
}
