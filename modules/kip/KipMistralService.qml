import QtQuick
import Quickshell
import Quickshell.Io

// /ask-mistral: one question through Mistral's `vibe` CLI in headless mode
// (KipTheme.mistralCommand). Same surface as the other answer services.
//
// It runs with no tools from an empty folder, so it cannot read or change
// anything here. Vibe prints finished messages, not partial text, so the answer
// appears all at once. The last assistant message is the answer.
Item {
    id: rootKipMistralService

    required property QtObject theme

    readonly property bool mock: false
    readonly property string providerLabel: "Mistral"
    readonly property QtObject kt: theme.modules.kip
    readonly property string systemPromptPath: Quickshell.shellDir + "/modules/kip/ask-mistral-system.md"

    // idle | generating | done | error
    property string status: "idle"
    property string kind: ""
    property string query: ""
    readonly property var results: []
    readonly property var rawSources: []
    readonly property bool explain: false
    property string answer: ""
    property string errorText: ""
    // limit | auth | malformed | mistral | mistral-missing
    property string errorKind: ""
    property string eventKey: ""
    readonly property string model: ""
    property int requestId: 0
    property bool backendAvailable: true

    readonly property bool busy: status === "generating"

    property var activeProcess: null
    property int malformedLines: 0

    Component {
        id: streamProcessComponent

        Process {
            id: streamProcess

            property int ownerId: -1

            stdout: SplitParser {
                onRead: data => rootKipMistralService.handleStreamLine(streamProcess.ownerId, data)
            }

            stderr: StdioCollector {
                id: streamStderr

                waitForEnd: true
            }

            onExited: exitCode => rootKipMistralService.finishStream(streamProcess.ownerId, exitCode, streamStderr.text)
        }
    }

    Process {
        id: availabilityProcess

        command: ["/usr/bin/which", rootKipMistralService.kt.mistralCommand[0]]
        running: true

        stdout: StdioCollector {}
        stderr: StdioCollector {}

        onExited: exitCode => rootKipMistralService.backendAvailable = exitCode === 0
    }

    function general(text) {
        reset();
        kind = "mistral";
        query = text;
        status = "generating";
        eventKey = "general.generating";

        if (!backendAvailable) {
            fail("mistral-missing", "'" + kt.mistralCommand[0] + "' is not on PATH for Quickshell.");
            availabilityProcess.running = true;
            return;
        }

        // Joined to the flag, so a question starting with "-" stays a question.
        const process = streamProcessComponent.createObject(rootKipMistralService, {
            ownerId: requestId,
            command: kt.mistralCommand.concat(["--system-prompt-file", systemPromptPath, "--prompt=" + text])
        });

        activeProcess = process;
        process.running = true;
    }

    function cancel() {
        requestId++;

        if (activeProcess) {
            const process = activeProcess;

            activeProcess = null;
            process.running = false;
            process.destroy();
        }
    }

    function reset() {
        cancel();
        status = "idle";
        kind = "";
        query = "";
        answer = "";
        errorText = "";
        errorKind = "";
        eventKey = "";
        malformedLines = 0;
    }

    function handleStreamLine(ownerId, line) {
        if (ownerId !== requestId)
            return;

        const trimmed = String(line).trim();

        if (trimmed.length === 0)
            return;

        let event = null;

        try {
            event = JSON.parse(trimmed);
        } catch (error) {
            malformedLines++;
            return;
        }

        // Reasoning, tool effects and anything newer are ignored on purpose.
        if (event.type !== "message" || event.role !== "assistant" || !Array.isArray(event.content))
            return;

        const text = event.content.filter(part => part.type === "text").map(part => part.text || "").join("");

        if (text.length > 0)
            answer = text;
    }

    function finishStream(ownerId, exitCode, stderrText) {
        if (ownerId !== requestId)
            return;

        if (activeProcess) {
            const process = activeProcess;

            activeProcess = null;
            process.destroy();
        }

        if (exitCode === 0 && answer.length > 0) {
            status = "done";
            eventKey = "general.completed";
            return;
        }

        // Vibe's own notice about the keyring is not the error.
        const lines = String(stderrText || "").trim().split("\n").filter(line => line.indexOf("Reading API keys") === -1);
        const detail = lines[lines.length - 1] ? lines[lines.length - 1].slice(0, 300) : "";

        answer = "";

        if (exitCode === 3)
            fail("limit", "Mistral stopped at its turn or price limit (KipTheme.mistralCommand) before answering.");
        else if (/api.?key|unauthori[sz]ed|401/i.test(detail))
            fail("auth", detail + " Run vibe --setup in a terminal.");
        else if (malformedLines > 0)
            fail("malformed", "vibe printed something that is not JSON." + (detail ? " stderr: " + detail : ""));
        else if (exitCode !== 0)
            fail("mistral", "vibe exited with code " + exitCode + "." + (detail ? " " + detail : ""));
        else
            fail("malformed", "Mistral finished without an answer.");
    }

    function fail(nextKind, message) {
        status = "error";
        errorKind = nextKind;
        errorText = message;
        eventKey = nextKind === "malformed" ? "error.malformed" : "error.backend";
    }

    function citedAnswer(text) {
        return text;
    }
}
