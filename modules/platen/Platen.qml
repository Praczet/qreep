import QtQuick
import Quickshell
import Quickshell.Io

// Fast notes on an old typewriter. Four ways in: an empty sheet, a project's sheet, the last
// note, and today's calendar page. See README.md.
Scope {
    id: rootPlaten

    required property QtObject theme
    // modules/osd, or null in the preview.
    property QtObject osd: null
    // modules/kip, which knows how to run what a book's page opens with. Null in the preview.
    property QtObject kipController: null
    // The pages a book can be read in, which close to the shelf again: bymyheart and bymymind.
    property var readers: []
    property bool open: false
    // new | project | book | last | journal: which way it was opened, so the same shortcut closes it.
    property string entry: ""
    // The note Ctrl+J left for the journal page: { id, template }.
    property var cameFrom: null
    // What entry goes back to when a move or a step brings no other sheet.
    property string heldEntry: ""
    property bool moving: false
    property bool ipcEnabled: true
    property string layerName: "qreep-platen"
    property var extraKeys: null
    readonly property QtObject pt: theme.modules.platen
    readonly property alias service: platenService
    readonly property alias templates: platenTemplates
    readonly property alias bookshelf: platenBookshelf
    readonly property alias sounds: platenSounds
    // The keyboard sound of wayvibes would play on top of the typewriter. Only while the paper
    // has the keys; searching for a book sounds as usual.
    readonly property bool quietsWayvibes: open && desk !== null && desk.view.editor.activeFocus && (pt.sound === "off" || platenSounds.ready)
    readonly property var desk: panelLoader.item ? panelLoader.item.desk : null

    PlatenService {
        id: platenService

        templates: platenTemplates
    }

    Connections {
        target: platenService

        function onStayed() {
            rootPlaten.entry = rootPlaten.heldEntry;
        }

        function onFailed() {
            if (rootPlaten.heldEntry.length > 0)
                rootPlaten.entry = rootPlaten.heldEntry;
            rootPlaten.heldEntry = "";
        }

        function onOpened(answer) {
            rootPlaten.heldEntry = "";
            // The note it points to may just have moved to the journal page.
            if (rootPlaten.cameFrom && rootPlaten.moving)
                rootPlaten.cameFrom = null;
            rootPlaten.moving = false;
        }
    }

    PlatenBooks {
        id: platenBooks

        pt: rootPlaten.pt
        environment: platenService.environment
    }

    PlatenLibrary {
        id: platenLibrary

        environment: platenService.environment
    }

    PlatenSounds {
        id: platenSounds

        pt: rootPlaten.pt
        active: rootPlaten.open
    }

    PlatenBookshelf {
        id: platenBookshelf

        theme: rootPlaten.theme
        library: platenLibrary
        readers: rootPlaten.readers

        onPageRequested: (page, line) => rootPlaten.openPage(page, line)
        onOpenRequested: (option, path) => rootPlaten.openWith(option, path)
        onBookWanted: title => rootPlaten.findBook(title)
        onInterviewWanted: page => rootPlaten.interview(page)
        onOpenChanged: {
            if (!open && !rootPlaten.open)
                platenLibrary.stop();
        }
    }

    PlatenTemplates {
        id: platenTemplates

        log: rootPlaten.theme.paletteLog
        onErrorChanged: {
            if (rootPlaten.desk && error.length > 0)
                rootPlaten.desk.say(error, true);
        }
    }

    IpcHandler {
        target: "qreep-platen"
        enabled: rootPlaten.ipcEnabled

        function toggle() {
            rootPlaten.toggle("new", "plain");
        }

        function last() {
            rootPlaten.toggle("last", "");
        }

        function journal() {
            rootPlaten.toggle("journal", rootPlaten.pt.journalTemplate);
        }

        // A new note, starting with the choice of its project.
        function project() {
            if (rootPlaten.open && rootPlaten.entry === "project") {
                rootPlaten.finish();
                return;
            }
            rootPlaten.show("new", "plain");
            rootPlaten.entry = "project";
            rootPlaten.desk.browse(true);
        }

        // Finds a book, or opens the page you have. The title may be rough or empty.
        function book(title: string) {
            rootPlaten.findBook(title);
        }

        // The book shelf in its window or page, searched for `query` when it is not empty.
        function books(query: string) {
            rootPlaten.showBooks(query);
        }

        // The same as a full-screen page, whatever Ctrl+Enter chose last. For the launcher.
        function booksPage() {
            rootPlaten.showBooks("", "page");
        }

        function template(name: string): string {
            if (!platenTemplates.all[name])
                return "No template called '" + name + "'. There are: " + platenTemplates.names.join(", ") + ".";
            rootPlaten.show("new", name);
            return name;
        }

        function hideMe() {
            rootPlaten.finish();
        }
    }

    LazyLoader {
        id: panelLoader

        active: rootPlaten.open || closeTimer.running

        PlatenPanel {
            pt: rootPlaten.pt
            service: platenService
            templates: platenTemplates
            books: platenBooks
            library: platenLibrary
            panelOpen: rootPlaten.open
            layerName: rootPlaten.layerName
            extraKeys: rootPlaten.extraKeys
            sounds: platenSounds

            onCloseRequested: rootPlaten.hide()
            onInterviewRequested: page => rootPlaten.interview(page)
            onAnnounced: (title, message) => rootPlaten.announce(title, message)
            onDraftRequested: (id, template) => rootPlaten.openDraft(id, template)
            onJournalRequested: rootPlaten.switchJournal()
            onMoveRequested: rootPlaten.moveToJournal()
            onPageRequested: (page, line) => rootPlaten.openPage(page, line)
            onOpenRequested: (option, path) => rootPlaten.openWith(option, path)
            onNewNoteRequested: template => rootPlaten.show("new", template)
            onStepRequested: direction => rootPlaten.step(direction)
        }
    }

    Timer {
        id: closeTimer

        interval: rootPlaten.pt.fadeDuration + 40
    }

    // On the shell's own message, which stays when the paper is gone.
    function announce(title, message) {
        if (osd)
            osd.showMessage(message, pt.announceDuration, "top", title, "document-save-symbolic");
        else if (desk)
            desk.say(message, false);
    }

    function openDraft(id, template) {
        if (open && desk)
            desk.leave();
        cameFrom = null;
        entry = "";
        platenService.openById(id, template);
    }

    // Puts the paper away like Esc: what you typed is saved first.
    function finish() {
        if (open && desk)
            desk.close();
        else
            hide();
    }

    function toggle(which, template) {
        if (open && entry === which)
            finish();
        else
            show(which, template);
    }

    // To the journal page, and from there back to the note. Without one, to an empty sheet.
    function switchJournal() {
        const note = platenService.note;

        if (!note)
            return;
        // An older day's page is a note like any other here.
        if (note.id !== "journal-" + Qt.formatDate(new Date(), "yyyy-MM-dd")) {
            show("journal", pt.journalTemplate);
            cameFrom = { id: note.id, template: note.template };
        } else if (cameFrom) {
            desk.leave();
            entry = "new";
            platenService.openById(cameFrom.id, cameFrom.template);
            cameFrom = null;
        } else {
            show("new", "plain");
        }
    }

    function moveToJournal() {
        const text = desk.view.text;

        if (!platenService.note)
            return;
        desk.hold();
        heldEntry = entry;
        entry = "journal";
        moving = true;
        platenService.moveToJournal(text, pt.journalTemplate);
    }

    function step(direction) {
        if (!platenService.note)
            return;
        desk.hold();
        heldEntry = entry;
        // No shortcut opened this one, so none of them should close it.
        entry = "";
        platenService.step(direction);
    }

    function show(which, template) {
        if (open && desk)
            desk.leave();
        cameFrom = null;
        closeTimer.stop();
        entry = which;
        open = true;
        platenService.openNote(which, template);
    }

    function findBook(title) {
        if (open && entry === "book" && title.length === 0) {
            finish();
            return;
        }
        // An open sheet stays under the finder.
        if (!open)
            show("new", "plain");
        entry = "book";
        desk.findBook(title);
    }

    // Platen covers the whole screen, so while it is open the shelf's window would be behind it:
    // then Platen goes back to that window, or shows its own shelf over the paper.
    function showBooks(query, as) {
        // It is there already, under the page you read.
        if (platenBookshelf.covered) {
            readers.forEach(reader => reader.hide());
            if (query.length > 0)
                platenBookshelf.show(query, as);
        } else if (open && platenBookshelf.open) {
            finish();
            if (query.length > 0)
                platenBookshelf.show(query);
        } else if (open && desk.shelf.shown && query.length === 0) {
            finish();
        } else if (open) {
            desk.showShelf(query);
        } else if (platenBookshelf.open && query.length === 0) {
            platenBookshelf.hide();
        } else {
            platenBookshelf.show(query, as);
        }
    }

    function openPage(page, line) {
        makeRoom();
        platenService.openPage(page, line);
    }

    // A book's page with one of KIP's openers. The paper would cover it, so it goes; what is on it
    // stays a draft.
    function openWith(option, path) {
        hide();
        if (kipController)
            kipController.runAction({ absolutePath: path, path: path, file: path.replace(/^.*\//, "") }, option);
        else
            console.warn("platen: nothing here can open", path);
    }

    // The talk about a book, new or where it stopped.
    function interview(page) {
        makeRoom();
        platenService.openInterview(page);
    }

    function makeRoom() {
        if (open && desk)
            desk.leave();
        closeTimer.stop();
        cameFrom = null;
        entry = "";
        open = true;
    }

    function hide() {
        if (!open)
            return;
        platenBooks.stop();
        // The page may read differently now.
        if (platenBookshelf.open)
            platenLibrary.load();
        else
            platenLibrary.stop();
        if (desk)
            desk.keep();
        closeTimer.restart();
        open = false;
    }
}
