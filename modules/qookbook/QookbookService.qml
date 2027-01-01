import QtQuick
import Quickshell
import Quickshell.Io

// Your recipe pages, and the drafts that wait in Platen, read by tools/qookbook.
Scope {
    id: rootQookbookService

    required property string tool
    property var recipes: []
    property string error: ""
    // A new recipe is on its way.
    property bool adding: false
    readonly property bool loading: reader.running

    function load() {
        if (!reader.running)
            reader.running = true;
    }

    Process {
        id: reader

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
                rootQookbookService.recipes = JSON.parse(list.text).recipes;
                rootQookbookService.error = "";
            } catch (failure) {
                rootQookbookService.error = failure.message;
            }
        })
    }
}
