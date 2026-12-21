import QtQuick

// What wants attention on which workspace: terminal bells (amber, gone once you
// look) and status reports (red or amber, gone once the writer says so). No
// Quickshell in here, so qmltestrunner can load it: tests/tst_workspace_signals.qml.
QtObject {
    id: rootWorkspaceSignals

    // Window address -> true.
    property var bells: ({})
    // Report file path -> report.
    property var reports: ({})
    readonly property int maxTextLength: 160

    // Events say 55a0…, hyprctl clients says 0x55a0….
    function addressKey(address) {
        return String(address || "").trim().toLowerCase().replace(/^0x/, "");
    }

    function ring(address) {
        const key = addressKey(address);

        if (key.length > 0)
            bells[key] = true;
    }

    // Hyprland reuses addresses, so a closed window must not leave its bell behind.
    function forgetWindow(address) {
        delete bells[addressKey(address)];
    }

    function clearSeen(clients, visibleNames) {
        for (const client of clients) {
            if (client && client.workspace && visibleNames.indexOf(String(client.workspace.name)) >= 0)
                forgetWindow(client.address);
        }
    }

    // Returns false when the text is not a usable report; the old one is dropped then.
    function setReport(path, text) {
        delete reports[path];

        try {
            const raw = JSON.parse(text);
            const workspace = cleanText(raw.workspace);

            if (workspace.length === 0 || ["error", "warning"].indexOf(raw.level) < 0)
                return false;

            reports[path] = {
                workspace: workspace,
                level: raw.level,
                title: cleanText(raw.title),
                message: cleanText(raw.message),
                file: cleanText(raw.file),
                pid: Number.isInteger(raw.pid) && raw.pid > 0 ? raw.pid : 0
            };
            return true;
        } catch (failure) {
            return false;
        }
    }

    function dropReport(path) {
        delete reports[path];
    }

    function dropReportsOf(pids) {
        for (const path of Object.keys(reports)) {
            if (pids.indexOf(reports[path].pid) >= 0)
                delete reports[path];
        }
    }

    function reportPids() {
        return Object.values(reports).map(report => report.pid).filter(pid => pid > 0);
    }

    // { level: "" | "warning" | "error", lines: [text] }, errors first.
    function forWorkspace(name, clients) {
        const found = Object.values(reports).filter(report => report.workspace === name);
        const errors = found.filter(report => report.level === "error");
        const ringing = clients.filter(client => bells[addressKey(client.address)] === true);
        const lines = errors.concat(found.filter(report => report.level !== "error")).map(reportLine);

        for (const client of ringing)
            lines.push("Rang the bell: " + (cleanText(client.title) || cleanText(client.class) || "a window"));

        return {
            level: errors.length > 0 ? "error" : lines.length > 0 ? "warning" : "",
            lines: lines
        };
    }

    function reportLine(report) {
        const what = [report.title, report.message].filter(text => text.length > 0).join(": ");
        const line = (report.level === "error" ? "Error" : "Warning") + (what.length > 0 ? " · " + what : "");

        return report.file.length > 0 ? line + "\n    " + report.file : line;
    }

    // One short line. The tooltip would read "<" as the start of rich text.
    function cleanText(value) {
        const text = String(value ?? "").replace(/\s+/g, " ").trim().replace(/</g, "‹");

        return text.length > maxTextLength ? text.slice(0, maxTextLength - 1) + "…" : text;
    }
}
