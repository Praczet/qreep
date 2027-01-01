import QtQuick
import Quickshell
import Quickshell.Io

// Recipes: the page to look at them, and the way in. A link, a PDF, a pasted text or what you told becomes a draft in Platen
// while you do something else. tools/qookbook/qookbook does the work.
Scope {
    id: rootQookbook

    required property QtObject theme
    property QtObject osd: null
    property QtObject platenController: null
    // By my heart and By my mind. The page stays under them, so closing them is being back on it.
    property var readers: []
    property bool open: false
    readonly property bool reading: readers.some(reader => reader.open)
    // It let one of them over itself. Not so when that was called up over it.
    property bool under: false
    readonly property bool covered: open && under && reading
    // Gone for the editor: where you were, { words, page }. It is back when the reader that went there closes.
    property var kept: null
    property bool editing: false
    readonly property var body: loader.item ? loader.item.body : null
    // What the page is to show, once it is there: { words, page }
    property var pending: null

    onBodyChanged: settle()
    readonly property string tool: Quickshell.shellDir + "/tools/qookbook/qookbook"
    readonly property string ai: theme.config.choice("qookbook.ai", "claude", ["claude", "codex", "vibe", "ollama"])
    readonly property string model: String(theme.config.get("qookbook.model", ""))
    // One recipe at a time; the others wait here, as { words for the tool, source: what you gave it }.
    property var waiting: []

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-qookbook"

        function toggle() {
            if (rootQookbook.open)
                rootQookbook.hide();
            else
                rootQookbook.show("");
        }

        function showMe() {
            rootQookbook.show("");
        }

        function hideMe() {
            rootQookbook.hide();
        }

        // The page, searched for some words.
        function search(words: string) {
            rootQookbook.show(words);
        }

        // `source` is a link, the absolute path of a PDF, or the text of a recipe.
        function add(source: string): string {
            return rootQookbook.add(source);
        }
    }

    QookbookTheme {
        id: qookbookTheme

        qreep: rootQookbook.theme
    }

    QookbookService {
        id: recipeService

        tool: rootQookbook.tool
        ai: rootQookbook.ai
        model: rootQookbook.model
        adding: reader.running || rootQookbook.waiting.length > 0
    }

    LazyLoader {
        id: loader

        active: rootQookbook.open || closeTimer.running

        QookbookPage {
            st: qookbookTheme
            service: recipeService
            wallpaperPath: rootQookbook.theme.modules.wallpaper.currentWallpaperFile
            panelOpen: rootQookbook.open
            covered: rootQookbook.covered
        }
    }

    // Keeps the page alive while it leaves.
    Timer {
        id: closeTimer

        interval: qookbookTheme.exitDuration + 40
    }

    Connections {
        target: rootQookbook.body

        // Later, all of these: they may destroy the window whose key press this still is.
        function onCloseRequested() {
            Qt.callLater(rootQookbook.hide);
        }

        function onAddRequested(source) {
            Qt.callLater(rootQookbook.add, source);
        }

        function onTellRequested(talk) {
            Qt.callLater(rootQookbook.read, ["tell", JSON.stringify(talk)], "");
        }

        function onOpenRequested(recipe, option) {
            Qt.callLater(rootQookbook.leaveFor, recipe, option);
        }
    }

    Instantiator {
        model: rootQookbook.readers

        Connections {
            required property var modelData

            target: modelData

            // The page over it goes on to another program, which needs the screen.
            function onLeft(comesBack) {
                rootQookbook.editing = comesBack;
                if (rootQookbook.covered) {
                    rootQookbook.kept = comesBack ? { words: rootQookbook.body.query, page: rootQookbook.body.selectedPage } : null;
                    rootQookbook.open = false;
                } else if (!comesBack) {
                    rootQookbook.kept = null;
                }
            }
        }
    }

    onReadingChanged: {
        if (reading) {
            editing = false;
        } else if (kept && !editing) {
            appear(kept);
        } else if (open) {
            // It may have been changed there.
            recipeService.load();
        }
    }

    function show(words) {
        appear({ words: words, page: "" });
    }

    function appear(place) {
        under = false;
        kept = null;
        closeTimer.stop();
        open = true;
        recipeService.load();
        pending = place;
        settle();
    }

    function settle() {
        if (!body || pending === null)
            return;
        body.open(pending.words, pending.page);
        pending = null;
    }

    function hide() {
        if (!open)
            return;
        closeTimer.restart();
        open = false;
    }

    function leaveFor(recipe, option) {
        if (!platenController)
            return;
        if (!reading && readers.some(reader => reader.openerId === option.id))
            under = true;
        else
            hide();
        if (option.id === "platen")
            platenController.openPage(recipe.page, "");
        else
            platenController.openWith(option, recipe.path);
    }

    function add(source) {
        // The tool reads 16 000 letters, and a command line has an end.
        const wanted = source.trim().slice(0, 24000);

        if (wanted.length === 0)
            return "There is nothing to read. Give a link to a recipe, the path of a PDF, or its text.";
        return read(["add", wanted], wanted);
    }

    // `what` is the command of the tool and what it reads.
    function read(what, source): string {
        const message = reader.running ? "The recipe waits for the one before it." : "Reading the recipe. This takes about 15 seconds.";

        if (osd)
            osd.showMessage(message, 2600, "top", "Qookbook", "accessories-text-editor-symbolic");
        waiting = waiting.concat([{ words: [what[0], "--provider", ai, "--model", model, "--", what[1]], source: source }]);
        next();
        return message + " A notification says when the draft is ready.";
    }

    function next() {
        if (reader.running || waiting.length === 0)
            return;
        const one = waiting[0];

        reader.source = one.source;
        reader.command = [tool].concat(one.words);
        reader.running = true;
        waiting = waiting.slice(1);
    }

    function finish(source, exitCode, output, complaint) {
        let answer = null;

        try {
            answer = exitCode === 0 ? JSON.parse(output) : null;
        } catch (problem) {
            console.warn("qookbook: not an answer:", problem);
        }
        if (answer && body && body.isIdle)
            body.awaited = (answer.created ? "draft " : "") + answer.page;
        if (open)
            recipeService.load();
        if (answer)
            notice.createObject(rootQookbook, { page: (answer.created ? "draft " : "") + answer.page }).say(answer.page, [answer.message].concat(answer.notes).join("\n"));
        else
            notice.createObject(rootQookbook).say("No recipe", (complaint.trim() || tool + " stopped with exit status " + exitCode + " and no explanation.") + (source ? "\n" + (source.length > 200 ? source.slice(0, 80) + "…" : source) : ""));
        next();
    }

    Process {
        id: reader

        property string source: ""

        stdout: StdioCollector {
            id: answerText
        }
        stderr: StdioCollector {
            id: complaintText
        }

        onExited: exitCode => Qt.callLater(rootQookbook.finish, source, exitCode, answerText.text, complaintText.text)
    }

    // A notification lives until you click it, and there can be more than one.
    Component {
        id: notice

        Process {
            id: one

            // As the page's selectedPage has it.
            property string page: ""

            function say(title, body) {
                // Markup is allowed there, and a recipe can hold anything.
                const plain = body.replace(/&/g, "&amp;").replace(/</g, "&lt;");

                command = ["notify-send", "--app-name=Qookbook", "--icon=accessories-text-editor-symbolic"].concat(page.length > 0 ? ["--action=default=Open", "--action=open=Show it"] : []).concat(["--", title, plain]);
                running = true;
            }

            stdout: StdioCollector {
                id: clicked
            }

            onExited: {
                if (page.length > 0 && clicked.text.trim().length > 0)
                    rootQookbook.appear({ words: "", page: page });
                one.destroy();
            }
        }
    }
}
