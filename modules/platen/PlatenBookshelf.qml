import QtQuick
import Quickshell

// The shelf without the typewriter: a window, or a full-screen page. Ctrl+Enter swaps them and
// the choice is kept as platen.shelfMode. Platen opens the pages it asks for.
Scope {
    id: rootPlatenBookshelf

    required property QtObject theme
    required property QtObject library
    property bool open: false
    // window | page for this time only, or "" for the saved choice.
    property string asked: ""
    readonly property string mode: asked || theme.modules.platen.shelfMode
    readonly property var surface: mode === "page" ? pageLoader.item : windowLoader.item
    readonly property var shelf: surface ? surface.shelf : null

    // What the frame shows once it is there: { query, place }
    property var pending: null

    signal pageRequested(string page, string line)
    signal openRequested(var option, string path)
    signal bookWanted(string title)
    signal interviewWanted(string page)

    onShelfChanged: settle()

    PlatenShelfTheme {
        id: shelfTheme

        pt: rootPlatenBookshelf.theme.modules.platen
    }

    LazyLoader {
        id: windowLoader

        active: rootPlatenBookshelf.open && rootPlatenBookshelf.mode === "window"

        PlatenShelfWindow {
            st: shelfTheme
            library: rootPlatenBookshelf.library

            onCloseRequested: rootPlatenBookshelf.hide()
        }
    }

    LazyLoader {
        id: pageLoader

        active: rootPlatenBookshelf.mode === "page" && (rootPlatenBookshelf.open || closeTimer.running)

        PlatenShelfPage {
            st: shelfTheme
            library: rootPlatenBookshelf.library
            wallpaperPath: rootPlatenBookshelf.theme.modules.wallpaper.currentWallpaperFile
            panelOpen: rootPlatenBookshelf.open

            onCloseRequested: rootPlatenBookshelf.hide()
        }
    }

    // Keeps the page alive while it leaves.
    Timer {
        id: closeTimer

        interval: shelfTheme.exitDuration + 40
    }

    Connections {
        target: rootPlatenBookshelf.shelf

        // Later, all of these: they may destroy the window whose key press this still is.
        function onChosen(page, line) {
            Qt.callLater(rootPlatenBookshelf.leaveFor, "page", page, line);
        }

        function onOpenRequested(option, path) {
            Qt.callLater(rootPlatenBookshelf.leaveFor, "file", path, option);
        }

        function onWanted(title) {
            Qt.callLater(rootPlatenBookshelf.leaveFor, "book", title, "");
        }

        function onInterviewWanted(page) {
            Qt.callLater(rootPlatenBookshelf.leaveFor, "interview", page, "");
        }

        function onLooked(key, value) {
            if (!rootPlatenBookshelf.theme.config.set("platen." + key, value))
                rootPlatenBookshelf.refuse();
        }

        function onClosed() {
            Qt.callLater(rootPlatenBookshelf.hide);
        }

        function onModeToggleRequested() {
            Qt.callLater(rootPlatenBookshelf.toggleMode);
        }
    }

    function show(query, as) {
        closeTimer.stop();
        asked = as || "";
        pending = { query: query, place: null };
        open = true;
        settle();
    }

    function settle() {
        if (!shelf || !pending)
            return;
        const wanted = pending;

        pending = null;
        shelf.open(wanted.query);
        if (wanted.place)
            shelf.goTo(wanted.place);
    }

    // The window stays, so several books can be read one after another.
    // `detail`: the line of a page, or what a file opens with.
    function leaveFor(what, name, detail) {
        if (mode === "page")
            hide();
        if (what === "page")
            pageRequested(name, detail);
        else if (what === "file")
            openRequested(detail, name);
        else if (what === "interview")
            interviewWanted(name);
        else
            bookWanted(name);
    }

    function hide() {
        if (!open)
            return;
        closeTimer.restart();
        open = false;
    }

    // Window is the default, so going back to it drops the key.
    function toggleMode() {
        if (!open || !shelf)
            return;
        const place = shelf.place();
        const saved = theme.modules.platen.shelfMode;
        const next = mode === "window" ? "page" : "window";
        const isSaved = next === saved || (next === "page" ? theme.config.set("platen.shelfMode", "page") : theme.config.unset("platen.shelfMode"));

        if (!isSaved) {
            refuse();
            return;
        }
        asked = "";
        pending = { query: place.query, place: place };
        settle();
    }

    function refuse() {
        shelf.tell("Not changed: ~/.config/qreep/settings.json is not valid JSON. Fix that file, then press the key again.", true);
    }
}
