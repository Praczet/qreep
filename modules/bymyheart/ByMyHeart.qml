import QtQuick
import Quickshell
import Quickshell.Io

// Learning a text by heart: it fades as you know it, and a lector reads it with you.
Scope {
    id: rootByMyHeart

    required property QtObject theme
    property bool open: false
    readonly property alias service: heartService
    // Runs what Ctrl+O picks. shell.qml sets it.
    property QtObject kipController: null
    // Its name in KipTheme.markdownOpeners.
    readonly property string openerId: "bymyheart"

    // Before it closes for another program. `comesBack`: only until the editor is closed.
    signal left(bool comesBack)

    // The file you read as a mind map. shell.qml connects it to bymymind.
    signal mapRequested(string path, var place)
    readonly property string speed: theme.config.choice("bymyheart.speed", "100", ["70", "85", "100"])
    // One choice for every diagram, here, in bymymind and in bymysoul.
    readonly property bool coded: theme.config.choice("bymysoul.code", "off", ["off", "on"]) === "on"

    ByMyHeartTheme {
        id: heartTheme

        qreep: rootByMyHeart.theme
    }

    ByMyHeartService {
        id: heartService

        journal: String(rootByMyHeart.theme.config.get("bymyheart.journal", heartTheme.kip.logseqGraphDir + "/journals"))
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
            rootByMyHeart.openAt(path, null, () => {});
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
            coded: rootByMyHeart.coded
            panelOpen: rootByMyHeart.open

            onCloseRequested: rootByMyHeart.hide()
            onOpenRequested: option => rootByMyHeart.openWith(option)
            onMapRequested: place => rootByMyHeart.mapRequested(heartService.text.slug, place)
            onCodedPicked: coded => {
                if (coded)
                    rootByMyHeart.theme.config.set("bymysoul.code", "on");
                else
                    rootByMyHeart.theme.config.unset("bymysoul.code");
            }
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

    // A file at the place you were at in the map. `then` runs when the page is there.
    function openAt(path, place, then) {
        heartLector.stop();
        heartService.read(path, problem => {
            if (problem.length === 0)
                heartService.goToPlace(place);
            show();
            heartService.error = problem;
            then();
        });
    }

    // KIP knows how to run each opener, and what Logseq calls a page.
    function openWith(option) {
        const path = heartService.text.slug;

        if (option.id !== "bymymind")
            left(false);
        hide();
        kipController.runAction({ absolutePath: path, path: path, file: path.replace(/^.*\//, "") }, option);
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
