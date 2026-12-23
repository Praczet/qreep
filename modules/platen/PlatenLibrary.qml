import QtQuick
import Quickshell
import Quickshell.Io

// Your book pages for the shelf, and the covers that arrive for them one by one.
Scope {
    id: rootPlatenLibrary

    // For the preview and tests, like PlatenService's.
    property var environment: ({})
    readonly property string tool: decodeURIComponent(String(Qt.resolvedUrl("../../tools/platen/book")).replace("file://", ""))
    property var books: []
    // page -> the cover that came after the list
    property var covers: ({})
    property string error: ""
    signal marked(string message, bool isError)

    readonly property bool loading: reader.running
    readonly property bool fetching: fetcher.running

    function load() {
        error = "";
        if (!reader.running)
            reader.running = true;
    }

    // date is yyyy-MM-dd; without one the book is being read again.
    function finish(page, date, status) {
        if (marker.running)
            return;
        marker.command = [tool, "finish", "--page", page].concat(date ? ["--date", date] : ["--undo", "--status", status]);
        marker.running = true;
    }

    function stop() {
        fetcher.running = false;
    }

    function coverOf(book): string {
        return book ? book.cover || covers[book.page] || "" : "";
    }

    Process {
        id: reader

        command: [rootPlatenLibrary.tool, "shelf"]
        environment: rootPlatenLibrary.environment
        stdout: StdioCollector {
            id: list
        }
        stderr: StdioCollector {
            id: problem
        }

        onExited: exitCode => Qt.callLater(() => {
            try {
                if (exitCode !== 0)
                    throw new Error(problem.text.trim() || "The book tool stopped with exit status " + exitCode + ".");
                rootPlatenLibrary.books = JSON.parse(list.text).books;
                if (rootPlatenLibrary.books.some(book => !rootPlatenLibrary.coverOf(book)))
                    fetcher.running = true;
            } catch (failure) {
                rootPlatenLibrary.error = failure.message;
            }
        })
    }

    Process {
        id: marker

        environment: rootPlatenLibrary.environment
        stdout: StdioCollector {
            id: done
        }
        stderr: StdioCollector {
            id: refused
        }

        onExited: exitCode => Qt.callLater(() => {
            let message = "";

            try {
                message = exitCode === 0 ? JSON.parse(done.text).message : "";
            } catch (failure) {
                message = "";
            }
            rootPlatenLibrary.marked(message || refused.text.trim() || "The book tool stopped with exit status " + exitCode + ". Look at the page in Logseq.", !message);
            rootPlatenLibrary.load();
        })
    }

    // Quiet: a cover that does not come leaves the cloth binding.
    Process {
        id: fetcher

        command: [rootPlatenLibrary.tool, "covers"]
        environment: rootPlatenLibrary.environment
        stdout: SplitParser {
            onRead: line => {
                try {
                    const found = JSON.parse(line);

                    if (found.cover)
                        rootPlatenLibrary.covers = Object.assign({}, rootPlatenLibrary.covers, { [found.page]: found.cover });
                } catch (problem) {
                    console.warn("platen: not a cover line:", line);
                }
            }
        }
    }
}
