import QtQuick
import Quickshell
import Quickshell.Io

// Your recipe pages, the drafts that wait in Platen, and the planned meals, read and written by tools/qookbook.
Scope {
    id: rootQookbookService

    required property string tool
    property var recipes: []
    property var meals: []
    property string error: ""
    // Why the last change of a meal did not happen, or a draft was not saved.
    property string complaint: ""
    // One change after the other, or the second would not see the first.
    property var waiting: []
    // A new recipe is on its way.
    property bool adding: false
    readonly property bool loading: reader.running

    function load() {
        if (!reader.running)
            reader.running = true;
    }

    // The words for the tool, such as ["cooked", "--", meal.key] or ["save", "--", recipe.page].
    function change(words) {
        waiting = waiting.concat([words]);
        next();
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

                if (answer.recipes)
                    rootQookbookService.recipes = answer.recipes;
                rootQookbookService.meals = answer.meals;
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
        id: reader

        // A meal was changed while it read.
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
                }
                rootQookbookService.error = "";
            } catch (failure) {
                rootQookbookService.error = failure.message;
            }
        })
    }
}
