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
    function setReport(path, text, now) {
        const previous = reports[path];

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
                // Writers repeat themselves on every save. It is still the same trouble.
                since: previous && previous.level === raw.level ? previous.since : Number(now ?? Date.now()),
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

    // { level: "" | "warning" | "error", alerts: [{ level, title, message, file }], problem },
    // errors first.
    // problem: the report of the error that began last, or null.
    function forWorkspace(name, clients) {
        const found = Object.values(reports).filter(report => report.workspace === name);
        const errors = found.filter(report => report.level === "error");
        const ringing = clients.filter(client => bells[addressKey(client.address)] === true);
        const alerts = errors.concat(found.filter(report => report.level !== "error"));

        for (const client of ringing)
            alerts.push({
                level: "warning",
                title: "Rang the bell",
                message: cleanText(client.title) || cleanText(client.class) || "a window",
                file: ""
            });

        return {
            level: errors.length > 0 ? "error" : alerts.length > 0 ? "warning" : "",
            alerts: alerts,
            problem: errors.reduce((newest, report) => newest && newest.since >= report.since ? newest : report, null)
        };
    }

    // Every error there is, newest first, on any workspace.
    function errors() {
        return Object.values(reports).filter(report => report.level === "error").sort((a, b) => b.since - a.since).map(report => ({
                    title: report.title,
                    message: report.message,
                    file: report.file
                }));
    }

    // One short line. Show it as plain text: "<" is common in error messages.
    function cleanText(value) {
        const text = String(value ?? "").replace(/\s+/g, " ").trim();

        return text.length > maxTextLength ? text.slice(0, maxTextLength - 1) + "…" : text;
    }
}
