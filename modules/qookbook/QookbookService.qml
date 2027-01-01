import QtQuick
import Quickshell
import Quickshell.Io

// Your recipe pages, the drafts that wait in Platen, the planned meals, the shopping lists and the recipe you are telling,
// read and written by tools/qookbook.
Scope {
    id: rootQookbookService

    required property string tool
    // Who asks, when you tell a recipe.
    property string ai: "claude"
    property string model: ""
    property var recipes: []
    property var meals: []
    // See QookbookShopping.js.
    property var shopping: ({ home: [], lists: {} })
    property var printers: []
    // A QR code of the words given to encode(), as SVG.
    property string code: ""
    // What just worked, such as a page on its way to a printer.
    property string said: ""
    property string error: ""
    // Why the last change did not happen, a draft was not saved, or nothing was printed.
    property string complaint: ""
    // One change after the other, or the second would not see the first.
    property var waiting: []
    // A new recipe is on its way.
    property bool adding: false
    readonly property bool loading: reader.running
    readonly property QookbookInterview interview: QookbookInterview {
        onWanted: (what, talk) => {
            if (what !== "ask") {
                rootQookbookService.change([what, "--", JSON.stringify(talk)]);
                return;
            }
            asker.command = [rootQookbookService.tool, "ask", "--provider", rootQookbookService.ai, "--model", rootQookbookService.model, "--", JSON.stringify(talk)];
            asker.talk = talk.id;
            asker.running = true;
        }
        onAskingChanged: {
            if (!asking)
                asker.running = false;
        }
    }

    function load() {
        if (!reader.running)
            reader.running = true;
    }

    // The words for the tool, such as ["cooked", "--", meal.key] or ["save", "--", recipe.page].
    function change(words) {
        waiting = waiting.concat([words]);
        next();
    }

    // wl-copy keeps it when this page is gone.
    function copy(text) {
        Quickshell.execDetached(["wl-copy", "--", text]);
    }

    function findPrinters() {
        finder.running = true;
    }

    function encode(text) {
        encoder.wanted = text;
        encoder.next();
    }

    function next() {
        if (writer.running || waiting.length === 0)
            return;
        writer.command = [tool].concat(waiting[0]);
        waiting = waiting.slice(1);
        reader.old = true;
        writer.running = true;
    }

    Process {
        id: writer

        stdout: StdioCollector {
            id: changed
        }
        stderr: StdioCollector {
            id: refusal
        }

        onExited: exitCode => Qt.callLater(() => {
            try {
                if (exitCode !== 0)
                    throw new Error(refusal.text.trim() || rootQookbookService.tool + " stopped with exit status " + exitCode + ", so nothing was changed.");
                const answer = JSON.parse(changed.text);

                for (const part of ["recipes", "meals", "shopping", "said"]) {
                    if (answer[part])
                        rootQookbookService[part] = answer[part];
                }
                rootQookbookService.interview.take(answer.talk);
                rootQookbookService.complaint = "";
            } catch (failure) {
                rootQookbookService.complaint = failure.message;
                // So that what you see is what there is.
                rootQookbookService.load();
            }
            rootQookbookService.next();
        })
    }

    Process {
        id: asker

        // Whose question it is.
        property string talk: ""

        stdout: StdioCollector {
            id: question
        }
        stderr: StdioCollector {
            id: silence
        }

        onExited: exitCode => Qt.callLater(() => {
            const interview = rootQookbookService.interview;

            if (running || !interview.talk || interview.talk.id !== talk)
                return;
            interview.arrive(exitCode === 0 ? JSON.parse(question.text).talk : null);
            if (exitCode !== 0)
                rootQookbookService.complaint = (silence.text.trim() || rootQookbookService.tool + " stopped with exit status " + exitCode + ".") + " Your answer is kept; Enter asks again.";
        })
    }

    Process {
        id: finder

        command: [rootQookbookService.tool, "print"]
        stdout: StdioCollector {
            onStreamFinished: {
                // Nothing came: then there is no printer, and the page says so when you ask for one.
                rootQookbookService.printers = text.length > 0 ? JSON.parse(text).printers : [];
            }
        }
    }

    Process {
        id: encoder

        property string wanted: ""
        property string made: ""

        function next() {
            if (running || wanted === made)
                return;
            made = wanted;
            rootQookbookService.code = "";
            if (made.length === 0)
                return;
            command = [rootQookbookService.tool, "code", "--", made];
            running = true;
        }

        stdout: StdioCollector {
            id: picture
        }

        onExited: exitCode => Qt.callLater(() => {
            if (exitCode === 0 && wanted === made)
                rootQookbookService.code = JSON.parse(picture.text).code;
            next();
        })
    }

    Process {
        id: reader

        // Something was changed while it read.
        property bool old: false

        onStarted: old = false
        command: [rootQookbookService.tool, "shelf"]
        stdout: StdioCollector {
            id: list
        }
        stderr: StdioCollector {
            id: problem
        }

        onExited: exitCode => Qt.callLater(() => {
            try {
                if (exitCode !== 0)
                    throw new Error(problem.text.trim() || rootQookbookService.tool + " stopped with exit status " + exitCode + ".");
                const shelf = JSON.parse(list.text);

                if (!reader.old) {
                    rootQookbookService.recipes = shelf.recipes;
                    rootQookbookService.meals = shelf.meals;
                    rootQookbookService.shopping = shelf.shopping;
                    // While one is written down it still looks as if it waits.
                    if (!rootQookbookService.adding)
                        rootQookbookService.interview.take(shelf.talk);
                }
                rootQookbookService.error = "";
            } catch (failure) {
                rootQookbookService.error = failure.message;
            }
        })
    }
}
