import QtQuick
import Quickshell
import Quickshell.Io

// Recipes. So far it takes one in: a link or a PDF becomes a draft in Platen, while you do something
// else. tools/qookbook/qookbook does the work.
Scope {
    id: rootQookbook

    required property QtObject theme
    property QtObject osd: null
    property QtObject platenController: null
    readonly property string tool: Quickshell.shellDir + "/tools/qookbook/qookbook"
    readonly property string ai: theme.config.choice("qookbook.ai", "claude", ["claude", "codex", "vibe", "ollama"])
    readonly property string model: String(theme.config.get("qookbook.model", ""))
    // One recipe at a time; the others wait here.
    property var waiting: []

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-qookbook"

        // `source` is a link, or the absolute path of a PDF.
        function add(source: string): string {
            return rootQookbook.add(source);
        }
    }

    function add(source) {
        const wanted = source.trim();

        if (wanted.length === 0)
            return "There is no link. Give a link to a recipe, or the path of a PDF.";
        waiting = waiting.concat([wanted]);
        const message = reader.running ? "The recipe waits for the one before it." : "Reading the recipe. This takes about 15 seconds.";

        if (osd)
            osd.showMessage(message, 2600, "top", "Qookbook", "accessories-text-editor-symbolic");
        next();
        return message + " A notification says when the draft is ready.";
    }

    function next() {
        if (reader.running || waiting.length === 0)
            return;
        reader.source = waiting[0];
        waiting = waiting.slice(1);
        reader.command = [tool, "add", "--provider", ai, "--model", model, "--", reader.source];
        reader.running = true;
    }

    function finish(source, exitCode, output, complaint) {
        let answer = null;

        try {
            answer = exitCode === 0 ? JSON.parse(output) : null;
        } catch (problem) {
            console.warn("qookbook: not an answer:", problem);
        }
        if (answer)
            notice.createObject(rootQookbook, { page: answer.page }).say(answer.page, [answer.message].concat(answer.notes).join("\n"));
        else
            notice.createObject(rootQookbook).say("No recipe", (complaint.trim() || tool + " stopped with exit status " + exitCode + " and no explanation.") + "\n" + source);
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

            property string page: ""

            function say(title, body) {
                // Markup is allowed there, and a recipe can hold anything.
                const plain = body.replace(/&/g, "&amp;").replace(/</g, "&lt;");

                command = ["notify-send", "--app-name=Qookbook", "--icon=accessories-text-editor-symbolic"].concat(page.length > 0 ? ["--action=default=Open", "--action=open=Open the draft"] : []).concat(["--", title, plain]);
                running = true;
            }

            stdout: StdioCollector {
                id: clicked
            }

            onExited: {
                if (page.length > 0 && clicked.text.trim().length > 0 && rootQookbook.platenController)
                    rootQookbook.platenController.openPage(page, "");
                one.destroy();
            }
        }
    }
}
