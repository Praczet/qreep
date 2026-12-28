import QtQuick
import Quickshell
import Quickshell.Io

// The book tool: one search or one page at a time. Stopping it leaves nothing half done,
// because the page is the last thing it writes.
Scope {
    id: rootPlatenBooks

    required property QtObject pt
    // For the preview and tests, like PlatenService's.
    property var environment: ({})
    readonly property string tool: decodeURIComponent(String(Qt.resolvedUrl("../../tools/platen/book")).replace("file://", ""))
    readonly property bool busy: runner.running && !stopped
    property string job: ""
    property bool stopped: false
    property var waiting: null

    signal found(var answer)
    signal written(var answer)
    // The next question of an interview, and the note made from one.
    signal asked(var answer)
    signal composed(var answer)
    signal filled(var answer)
    signal failed(string job, string message)

    function search(query) {
        start("search", ["--", query], "");
    }

    function write(book, status, medium, useAi) {
        start("write", ["--status", status, "--medium", medium].concat(useAi ? [] : ["--no-ai"]), JSON.stringify(book));
    }

    // interview | compose: the talk goes to the AI of platen.bookAi, with that book's page.
    // fill: `text` is the page as it is on the paper, and stays on this machine.
    function talk(name, page, text) {
        start(name, ["--page", page], JSON.stringify({ text: text }));
    }

    function start(name, args, input) {
        const next = { name: name, command: [tool, name, "--provider", pt.bookAi, "--model", pt.bookModel].concat(args), input: input };

        if (runner.running) {
            waiting = next;
            stop();
            return;
        }
        launch(next);
    }

    function launch(next) {
        waiting = null;
        stopped = false;
        job = next.name;
        runner.input = next.input;
        runner.command = next.command;
        runner.running = true;
    }

    function stop() {
        stopped = true;
        runner.running = false;
    }

    function finish(exitCode, output, errorOutput) {
        if (waiting) {
            launch(waiting);
            return;
        }
        if (stopped)
            return;
        let answer = null;

        try {
            answer = exitCode === 0 ? JSON.parse(output) : null;
        } catch (problem) {
            answer = null;
        }
        if (!answer)
            failed(job, errorOutput.trim() || tool + " stopped with exit status " + exitCode + " and no explanation.");
        else if (job === "search")
            found(answer);
        else if (job === "interview")
            asked(answer);
        else if (job === "compose")
            composed(answer);
        else if (job === "fill")
            filled(answer);
        else
            written(answer);
    }

    Process {
        id: runner

        property string input: ""

        environment: rootPlatenBooks.environment
        stdinEnabled: true
        stdout: StdioCollector {
            id: output
        }
        stderr: StdioCollector {
            id: errorOutput
        }

        onStarted: {
            write(input);
            stdinEnabled = false;
        }
        onExited: (exitCode, exitStatus) => {
            stdinEnabled = true;
            Qt.callLater(rootPlatenBooks.finish, exitCode, output.text, errorOutput.text);
        }
    }
}
