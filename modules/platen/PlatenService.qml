import QtQuick
import Quickshell
import Quickshell.Io

// The note on the paper, and the platen tool that keeps it. The tool owns the files; this
// asks it one thing at a time, in order, so a draft is on disk before the next note opens.
Scope {
    id: rootPlatenService

    // For the preview and tests: { PLATEN_DATA_DIR, PLATEN_LOGSEQ_DIR }
    property var environment: ({})
    readonly property string tool: decodeURIComponent(String(Qt.resolvedUrl("../../tools/platen/platen")).replace("file://", ""))
    property QtObject templates: null
    // { id, template, date }, or null before the first one.
    property var note: null
    // The text as the tool last had it.
    property string keptText: ""
    readonly property bool busy: runner.running || queue.length > 0
    property var queue: []
    property var current: null

    signal opened(var note)
    signal draftsAnswered(string message, bool isError)
    // No note in that direction. The one on the paper stays.
    signal stayed(string message)
    signal saved(string message, bool attention)
    signal failed(string message)

    function openNote(which, template) {
        const args = ["open", which];

        if (template)
            args.push("--template", template);
        enqueue({ kind: "open", args: args, input: "" });
    }

    function openById(id, template) {
        enqueue({ kind: "open", args: ["open", "note", "--id", id, "--template", template], input: "" });
    }

    // A page of the graph, by its file name without .md.
    function openPage(page, line) {
        landing = line || "";
        enqueue({ kind: "open", args: ["open", "page", "--page", page], input: "" });
    }

    // Notes with text that Logseq does not have, as far as was last asked.
    property var drafts: []
    property bool askingDrafts: false

    // drafts | file | discard | restore. Each answers with the list as it is then.
    function askDrafts(what, id) {
        askingDrafts = true;
        enqueue({ kind: "drafts", args: id ? [what, "--id", id] : [what], input: "" });
    }

    function openInterview(page) {
        enqueue({ kind: "open", args: ["open", "interview", "--page", page], input: "" });
    }

    // The line the page opens at; the desk goes there and clears it.
    property string landing: ""

    // older | newer
    function step(direction) {
        enqueue({ kind: "open", args: ["open", direction, "--id", note.id], input: "" });
    }

    // Its text goes to today's journal page, which opens.
    function moveToJournal(text, template) {
        enqueue({ kind: "open", args: ["move", "--template", template], input: noteWith(text) });
    }

    function useTemplate(name, text) {
        note = { id: note.id, template: name, date: note.date };
        enqueue({ kind: "keep", args: ["keep"], input: noteWith(text) });
    }

    // A draft. Quiet, and only when something changed.
    function keep(text) {
        if (!note || text === keptText)
            return;
        keptText = text;
        enqueue({ kind: "keep", args: ["keep"], input: noteWith(text) });
    }

    function save(text) {
        if (!note)
            return;
        keptText = text;
        enqueue({ kind: "save", args: ["save"], input: noteWith(text) });
    }

    function noteWith(text): string {
        const tags = templates ? templates.named(note.template).tags : null;

        return JSON.stringify({ id: note.id, template: note.template, date: note.date, text: text, tags: Array.isArray(tags) ? tags : [] });
    }

    function enqueue(job) {
        queue = queue.concat([job]);
        next();
    }

    function next() {
        if (runner.running || queue.length === 0)
            return;
        current = queue[0];
        queue = queue.slice(1);
        runner.command = [tool].concat(current.args);
        runner.running = true;
    }

    function finish(exitCode, output, errorOutput) {
        const job = current;
        let answer = null;

        current = null;
        if (exitCode === 0) {
            try {
                answer = JSON.parse(output);
            } catch (problem) {
                answer = null;
            }
        }
        if (job.kind === "drafts") {
            askingDrafts = false;
            if (answer)
                drafts = answer.drafts;
            draftsAnswered(answer ? answer.message : errorOutput.trim() || "Platen's tool stopped with exit status " + exitCode + ". No draft was changed.", !answer || answer.attention);
        } else if (!answer) {
            // Not on disk, so the next keep must try again.
            if (job.kind !== "open")
                keptText = "\u0000";
            failed(errorOutput.trim() || rootPlatenService.tool + " stopped with exit status " + exitCode + " and no explanation. Your text is still on the paper; copy it before you close.");
        } else if (answer.end) {
            stayed(answer.message);
        } else if (job.kind === "open") {
            note = { id: answer.id, template: answer.template, date: answer.date };
            keptText = answer.text;
            opened(answer);
        } else if (job.kind === "save") {
            saved(answer.message, answer.attention);
        }
        next();
    }

    Process {
        id: runner

        environment: rootPlatenService.environment
        stdinEnabled: true
        stdout: StdioCollector {
            id: output
        }
        stderr: StdioCollector {
            id: errorOutput
        }

        onStarted: {
            // On stdin: a note does not belong in the process list.
            write(rootPlatenService.current.input);
            stdinEnabled = false;
        }
        onExited: (exitCode, exitStatus) => {
            stdinEnabled = true;
            // Let `running` settle before the next one starts.
            Qt.callLater(rootPlatenService.finish, exitCode, output.text, errorOutput.text);
        }
    }
}
