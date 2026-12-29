import QtQuick
import Quickshell
import Quickshell.Io

// Learning a text by heart: it fades as you know it, and a lector reads it with you.
Scope {
    id: rootByMyHeart

    required property QtObject theme
    property bool open: false
    readonly property alias service: heartService
    readonly property string speed: theme.config.choice("bymyheart.speed", "100", ["70", "85", "100"])

    ByMyHeartTheme {
        id: heartTheme

        qreep: rootByMyHeart.theme
    }

    ByMyHeartService {
        id: heartService
    }

    ByMyHeartLector {
        id: heartLector

        speed: Number(rootByMyHeart.speed) / 100
    }

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-bymyheart"

        function toggle() {
            if (rootByMyHeart.open)
                rootByMyHeart.hide();
            else
                rootByMyHeart.show();
        }

        function showMe() {
            rootByMyHeart.show();
        }

        function hideMe() {
            rootByMyHeart.hide();
        }

        // Opens one text straight away. `slug` is its file name without .json.
        function learn(slug: string) {
            heartService.open(slug);
            rootByMyHeart.show();
        }

        // Any Markdown file, only to read it. `path` is absolute.
        function read(path: string) {
            heartLector.stop();
            heartService.read(path, problem => {
                rootByMyHeart.show();
                heartService.error = problem;
            });
        }
    }

    LazyLoader {
        active: rootByMyHeart.open || closeTimer.running

        ByMyHeartPanel {
            theme: rootByMyHeart.theme
            st: heartTheme
            service: heartService
            lector: heartLector
            speed: rootByMyHeart.speed
            panelOpen: rootByMyHeart.open

            onCloseRequested: rootByMyHeart.hide()
            onSpeedPicked: speed => {
                if (speed === "100")
                    rootByMyHeart.theme.config.unset("bymyheart.speed");
                else
                    rootByMyHeart.theme.config.set("bymyheart.speed", speed);
            }
        }
    }

    // Keeps the page alive while it leaves.
    Timer {
        id: closeTimer

        interval: heartTheme.exitDuration + 40
        // A file is put away; next time the page starts with your texts again.
        onTriggered: {
            if (heartService.reading)
                heartService.leave();
        }
    }

    // Your place is kept until Qreep restarts. An audio run goes on without the page.
    function show() {
        closeTimer.stop();
        heartService.error = "";
        heartService.refresh();
        open = true;
    }

    function hide() {
        if (!open)
            return;
        heartLector.stop();
        heartService.word = null;
        closeTimer.restart();
        open = false;
    }
}
