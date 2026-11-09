import QtQuick
import Quickshell
import Quickshell.Io

// /icon: asks the kip-icons worker (next to this file) for matching icons.
// One Process per search; a slower older search is ignored by request id.
Item {
    id: rootKipIconService

    required property QtObject theme

    readonly property QtObject kt: theme.modules.kip
    readonly property string worker: Quickshell.shellDir + "/modules/kip/kip-icons"

    // idle | loading | done | empty | error
    property string status: "idle"
    property string query: ""
    property var icons: []
    property int total: 0
    property string currentTheme: ""
    property string errorText: ""
    property string eventKey: ""
    property int requestId: 0
    property var activeProcess: null

    signal resultsReplaced

    Component {
        id: searchProcessComponent

        Process {
            id: searchProcess

            property int ownerId: -1

            stdout: StdioCollector {
                id: searchStdout

                waitForEnd: true
            }

            stderr: StdioCollector {
                id: searchStderr

                waitForEnd: true
            }

            onExited: exitCode => rootKipIconService.finish(searchProcess.ownerId, exitCode, searchStdout.text, searchStderr.text)
        }
    }

    // What is on screen stays until the new results land, so typing does not flash.
    function search(text) {
        cancel();
        query = text;
        status = "loading";

        if (icons.length === 0)
            eventKey = "icons.loading";

        const process = searchProcessComponent.createObject(rootKipIconService, {
            ownerId: requestId,
            command: ["python3", worker, "search", text, String(kt.iconSearchLimit)]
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
        query = "";
        icons = [];
        total = 0;
        currentTheme = "";
        errorText = "";
        eventKey = "";
    }

    function finish(ownerId, exitCode, stdoutText, stderrText) {
        if (ownerId !== requestId)
            return;

        if (activeProcess) {
            const process = activeProcess;

            activeProcess = null;
            process.destroy();
        }

        if (exitCode !== 0) {
            const lines = String(stderrText || "").trim().split("\n");

            fail("kip-icons exited with code " + exitCode + ". " + lines[lines.length - 1].slice(0, 200));
            return;
        }

        try {
            const result = JSON.parse(stdoutText);

            icons = result.icons;
            total = result.total;
            currentTheme = result.currentTheme;
        } catch (error) {
            fail("kip-icons printed something that is not JSON.");
            return;
        }

        status = icons.length > 0 ? "done" : "empty";
        eventKey = icons.length > 0 ? "icons.found" : "icons.empty";
        resultsReplaced();
    }

    function fail(message) {
        status = "error";
        errorText = message;
        eventKey = "icons.error";
        icons = [];
        total = 0;
    }
}
