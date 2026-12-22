import QtQuick
import QtQml.Models
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "../../../../core" as Core

QtObject {
    id: rootWorkspaceService

    property QtObject log
    property bool showEmptyWorkspaces: false
    property bool showNamedWorkspaces: true
    property bool showSpecialWorkspaces: true
    property int normalWorkspaceStart: 1
    property int normalWorkspaceEnd: 10
    property bool useHyprlandEvents: true
    property int refreshInterval: 10000
    property int eventRefreshDelay: 60
    property int titleRefreshDelay: 500
    property int refreshAfterDispatchDelay: 120
    property int tooltipMaxWindows: 8
    property var rawWorkspaces: []
    property var rawClients: []
    property var rawMonitors: []
    property var activeWorkspace: ({ id: 0, name: "" })
    property string activeSpecialWorkspaceName
    property var appIconAliases: ({
        "zen": "app.zen_browser.zen",
        "chrome-hnpfjngllnobngcgfapefoaidbinmjnm-default": "whatsapp-symbolic",
        "whatsapp web": "whatsapp-symbolic"
    })
    property var workspaceModel: []
    property var dispatchQueue: []

    readonly property Core.Log fallbackLog: Core.Log {}

    // Programs leave <name>.json here to mark a workspace; see README.md. It is the
    // runtime directory, so nothing outlives the login session.
    readonly property string reportDir: Quickshell.env("XDG_RUNTIME_DIR") + "/qreep/attention"

    readonly property WorkspaceSignals signals: WorkspaceSignals {}

    readonly property Process reportDirRunner: Process {
        command: ["mkdir", "-p", rootWorkspaceService.reportDir]
        running: true
        onExited: exitCode => {
            if (exitCode === 0)
                reportFolder.folder = "file://" + rootWorkspaceService.reportDir;
            else
                rootWorkspaceService.warn("Could not create", rootWorkspaceService.reportDir);
        }
    }

    readonly property FolderListModel reportFolder: FolderListModel {
        id: reportFolder

        nameFilters: ["*.json"]
        showDirs: false
    }

    readonly property Instantiator reportFiles: Instantiator {
        // Without a folder the model lists the current directory.
        active: String(reportFolder.folder).endsWith("/qreep/attention")
        model: reportFolder

        delegate: FileView {
            required property string filePath

            path: filePath
            watchChanges: true
            printErrors: false

            onFileChanged: reload()
            onLoaded: {
                if (!rootWorkspaceService.signals.setReport(filePath, text()))
                    rootWorkspaceService.warn("Ignored a workspace report that is not valid:", filePath);
                rootWorkspaceService.rebuildModel();
            }
        }

        onObjectRemoved: (index, file) => {
            rootWorkspaceService.signals.dropReport(file.filePath);
            rootWorkspaceService.rebuildModel();
        }
    }

    // A killed program cannot take its report back, so ask whether it still runs.
    readonly property Process deadPidRunner: Process {
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const dead = text.split("\n").filter(line => line.length > 0).map(Number);

                if (dead.length === 0)
                    return;

                rootWorkspaceService.signals.dropReportsOf(dead);
                rootWorkspaceService.rebuildModel();
            }
        }
    }

    readonly property Process workspacesRunner: Process {
        id: workspacesRunner

        stdout: StdioCollector {
            id: workspacesStdout

            waitForEnd: true
        }

        stderr: StdioCollector {
            id: workspacesStderr

            waitForEnd: true
        }

        onExited: (exitCode, exitStatus) => rootWorkspaceService.applyWorkspacesOutput(workspacesStdout.text, workspacesStderr.text, exitCode)
    }

    readonly property Process activeRunner: Process {
        id: activeRunner

        stdout: StdioCollector {
            id: activeStdout

            waitForEnd: true
        }

        stderr: StdioCollector {
            id: activeStderr

            waitForEnd: true
        }

        onExited: (exitCode, exitStatus) => rootWorkspaceService.applyActiveOutput(activeStdout.text, activeStderr.text, exitCode)
    }

    readonly property Process clientsRunner: Process {
        id: clientsRunner

        stdout: StdioCollector {
            id: clientsStdout

            waitForEnd: true
        }

        stderr: StdioCollector {
            id: clientsStderr

            waitForEnd: true
        }

        onExited: (exitCode, exitStatus) => rootWorkspaceService.applyClientsOutput(clientsStdout.text, clientsStderr.text, exitCode)
    }

    readonly property Process monitorsRunner: Process {
        id: monitorsRunner

        stdout: StdioCollector {
            id: monitorsStdout

            waitForEnd: true
        }

        stderr: StdioCollector {
            id: monitorsStderr

            waitForEnd: true
        }

        onExited: (exitCode, exitStatus) => rootWorkspaceService.applyMonitorsOutput(monitorsStdout.text, monitorsStderr.text, exitCode)
    }

    readonly property Process dispatchRunner: Process {
        onExited: (exitCode, exitStatus) => rootWorkspaceService.runNextDispatch()
    }

    readonly property Timer refreshTimer: Timer {
        interval: rootWorkspaceService.refreshInterval
        repeat: true
        running: true
        onTriggered: {
            rootWorkspaceService.refresh();
            rootWorkspaceService.checkReportPids();
        }
    }

    readonly property Timer refreshAfterDispatchTimer: Timer {
        interval: rootWorkspaceService.refreshAfterDispatchDelay
        repeat: false
        onTriggered: rootWorkspaceService.refresh()
    }

    readonly property Timer eventRefreshTimer: Timer {
        interval: rootWorkspaceService.eventRefreshDelay
        repeat: false
        onTriggered: rootWorkspaceService.refresh()
    }

    readonly property Timer titleRefreshTimer: Timer {
        interval: rootWorkspaceService.titleRefreshDelay
        repeat: false
        onTriggered: rootWorkspaceService.refreshClients()
    }

    readonly property Connections hyprlandEvents: Connections {
        target: Hyprland

        function onRawEvent(event) {
            rootWorkspaceService.handleHyprlandEvent(event);
        }
    }

    onShowEmptyWorkspacesChanged: rebuildModel()
    onShowNamedWorkspacesChanged: rebuildModel()
    onShowSpecialWorkspacesChanged: rebuildModel()
    onNormalWorkspaceStartChanged: rebuildModel()
    onNormalWorkspaceEndChanged: rebuildModel()
    onTooltipMaxWindowsChanged: rebuildModel()

    function refresh() {
        runJsonCommand(workspacesRunner, ["hyprctl", "workspaces", "-j"]);
        runJsonCommand(activeRunner, ["hyprctl", "activeworkspace", "-j"]);
        runJsonCommand(clientsRunner, ["hyprctl", "clients", "-j"]);
        runJsonCommand(monitorsRunner, ["hyprctl", "monitors", "-j"]);
    }

    function checkReportPids() {
        const pids = signals.reportPids();

        if (pids.length === 0 || deadPidRunner.running)
            return;

        deadPidRunner.command = ["sh", "-c", "for p; do [ -d \"/proc/$p\" ] || echo \"$p\"; done", "sh"].concat(pids.map(String));
        deadPidRunner.running = true;
    }

    function refreshClients() {
        runJsonCommand(clientsRunner, ["hyprctl", "clients", "-j"]);
    }

    function switchToWorkspace(workspace) {
        if (!workspace)
            return;

        if (workspace.isSpecial) {
            const specialName = specialWorkspaceName(workspace.name);
            dispatch("togglespecialworkspace", specialName);
            return;
        }

        // Named workspaces have no id. "name:" keeps a name like "e+1" a name.
        focusWorkspace(workspace.id > 0 ? String(workspace.id) : "name:" + workspace.name);
    }

    function focusWorkspace(workspaceName) {
        const requests = [];

        if (activeSpecialWorkspaceName.length > 0)
            requests.push(dispatchRequest("togglespecialworkspace", activeSpecialWorkspaceName));

        requests.push(dispatchRequest("workspace", workspaceName));
        queueDispatches(requests);
    }

    function switchByStep(step) {
        focusWorkspace(step > 0 ? "e+1" : "e-1");
    }

    function dispatch(dispatcher, argument) {
        queueDispatches([dispatchRequest(dispatcher, argument)]);
    }

    function focusClient(client) {
        const address = client && client.address ? String(client.address) : "";

        if (address.length === 0)
            return;

        dispatch("focuswindow", "address:" + address);
    }

    function dispatchRequest(dispatcher, argument) {
        return Hyprland.usingLua ? ["hyprctl", "dispatch", luaDispatch(dispatcher, argument)] : ["hyprctl", "dispatch", dispatcher, argument];
    }

    function queueDispatches(requests) {
        dispatchQueue = requests.filter(request => request && request.length > 0);
        runNextDispatch();
    }

    function runNextDispatch() {
        if (dispatchRunner.running || dispatchQueue.length === 0)
            return;

        const nextQueue = dispatchQueue.slice();
        const command = nextQueue.shift();

        dispatchQueue = nextQueue;
        dispatchRunner.running = false;
        dispatchRunner.command = command;
        dispatchRunner.running = true;
        refreshAfterDispatchTimer.restart();
    }

    function luaDispatch(dispatcher, argument) {
        const escapedArgument = luaString(argument);

        if (dispatcher === "workspace")
            return "hl.dsp.focus({ workspace = " + escapedArgument + " })";

        if (dispatcher === "togglespecialworkspace")
            return argument ? "hl.dsp.workspace.toggle_special(" + escapedArgument + ")" : "hl.dsp.workspace.toggle_special()";

        if (dispatcher === "focuswindow")
            return "hl.dsp.focus({ window = " + escapedArgument + " })";

        return "hl.dsp." + dispatcher + "(" + escapedArgument + ")";
    }

    function luaString(value) {
        return "\"" + String(value || "").replace(/\\/g, "\\\\").replace(/"/g, "\\\"") + "\"";
    }

    function handleHyprlandEvent(event) {
        if (!useHyprlandEvents || !event)
            return;

        const eventName = String(event.name || "");

        if (eventName === "activespecial")
            applyActiveSpecialEvent(event.data);

        if (eventName === "bell") {
            signals.ring(event.data);
            eventRefreshTimer.restart();
            return;
        }

        if (eventName === "closewindow")
            signals.forgetWindow(event.data);

        if (isWindowTitleEvent(eventName)) {
            titleRefreshTimer.restart();
            return;
        }

        if (!shouldRefreshForEvent(eventName))
            return;

        eventRefreshTimer.restart();
    }

    function applyActiveSpecialEvent(payload) {
        const name = String(payload || "").split(",")[0] || "";
        activeSpecialWorkspaceName = specialWorkspaceName(name);
        rebuildModel();
    }

    function shouldRefreshForEvent(eventName) {
        switch (eventName) {
        case "workspace":
        case "workspacev2":
        case "focusedmon":
        case "focusedmonv2":
        case "createworkspace":
        case "createworkspacev2":
        case "destroyworkspace":
        case "destroyworkspacev2":
        case "moveworkspace":
        case "moveworkspacev2":
        case "renameworkspace":
        case "activespecial":
        case "openwindow":
        case "openwindowv2":
        case "closewindow":
        case "movewindow":
        case "movewindowv2":
        case "urgent":
        case "fullscreen":
        case "changefloatingmode":
        case "monitoradded":
        case "monitorremoved":
            return true;
        default:
            return false;
        }
    }

    function isWindowTitleEvent(eventName) {
        return eventName === "windowtitle" || eventName === "windowtitlev2";
    }

    function runJsonCommand(runner, command) {
        if (runner.running)
            return;

        runner.running = false;
        runner.command = command;
        runner.running = true;
    }

    function applyWorkspacesOutput(stdoutText, stderrText, exitCode) {
        if (exitCode !== 0) {
            warn("Could not read Hyprland workspaces:", String(stderrText || "").trim());
            return;
        }

        rawWorkspaces = parseJsonArray(stdoutText, []);
        rebuildModel();
    }

    function applyActiveOutput(stdoutText, stderrText, exitCode) {
        if (exitCode !== 0) {
            warn("Could not read active Hyprland workspace:", String(stderrText || "").trim());
            return;
        }

        activeWorkspace = parseJsonObject(stdoutText, ({ id: 0, name: "" }));
        rebuildModel();
    }

    function applyClientsOutput(stdoutText, stderrText, exitCode) {
        if (exitCode !== 0) {
            warn("Could not read Hyprland clients:", String(stderrText || "").trim());
            return;
        }

        rawClients = parseJsonArray(stdoutText, []);
        rebuildModel();
    }

    function applyMonitorsOutput(stdoutText, stderrText, exitCode) {
        if (exitCode !== 0) {
            warn("Could not read Hyprland monitors:", String(stderrText || "").trim());
            return;
        }

        rawMonitors = parseJsonArray(stdoutText, []);
        activeSpecialWorkspaceName = activeSpecialFromMonitors(rawMonitors);
        rebuildModel();
    }

    function visibleWorkspaceNames() {
        const names = [];

        for (const monitor of rawMonitors) {
            for (const workspace of [monitor && monitor.activeWorkspace, monitor && monitor.specialWorkspace]) {
                if (workspace && String(workspace.name || "").length > 0)
                    names.push(String(workspace.name));
            }
        }

        return names;
    }

    function rebuildModel() {
        signals.clearSeen(rawClients, visibleWorkspaceNames());

        const clientsByWorkspace = clientsByWorkspaceName();
        const workspaceByName = {};
        const result = [];

        for (let index = 0; index < rawWorkspaces.length; index++) {
            const workspace = rawWorkspaces[index];

            if (!workspace || !workspace.name)
                continue;

            workspaceByName[String(workspace.name)] = workspace;
        }

        for (let number = normalWorkspaceStart; number <= normalWorkspaceEnd; number++) {
            const name = String(number);
            const workspace = workspaceByName[name] || ({ id: number, name: name, windows: 0 });
            const item = workspaceItem(workspace, clientsByWorkspace[name] || []);

            if (showEmptyWorkspaces || item.active || item.windowCount > 0)
                result.push(item);
        }

        for (let index = 0; index < rawWorkspaces.length; index++) {
            const workspace = rawWorkspaces[index];

            if (!workspace || !(isSpecialWorkspace(workspace) || isNamedWorkspace(workspace)))
                continue;

            const item = workspaceItem(workspace, clientsByWorkspace[String(workspace.name)] || []);

            const shown = item.isSpecial ? showSpecialWorkspaces : showNamedWorkspaces;

            if (shown && (item.active || item.windowCount > 0))
                result.push(item);
        }

        workspaceModel = result.sort((left, right) => {
            // Numbers, then names, then special ones.
            if (sortRank(left) !== sortRank(right))
                return sortRank(left) - sortRank(right);

            if (sortRank(left) === 0)
                return left.id - right.id;

            return left.displayName.localeCompare(right.displayName);
        });
    }

    function sortRank(item) {
        return item.isSpecial ? 2 : item.isNamed ? 1 : 0;
    }

    function workspaceItem(workspace, clients) {
        const name = String(workspace.name || workspace.id || "");
        const isSpecial = isSpecialWorkspace(workspace);
        const active = isActiveWorkspace(workspace);
        const specialActive = isSpecial && specialWorkspaceName(name) === activeSpecialWorkspaceName;
        const windowCount = clients.length > 0 ? clients.length : Number(workspace.windows || 0);
        const attention = signals.forWorkspace(name, clients);

        return {
            id: Number(workspace.id || 0),
            name: name,
            displayName: displayName(workspace),
            isSpecial: isSpecial,
            isNamed: isNamedWorkspace(workspace),
            active: active,
            specialActive: specialActive,
            empty: windowCount === 0,
            windowCount: windowCount,
            clients: clients,
            monitorBox: monitorBox(workspace),
            appGroups: appGroups(clients),
            tooltipTitle: tooltipTitle(workspace, windowCount),
            attention: attention.level,
            problem: attention.problem,
            alerts: attention.alerts,
            tooltipContent: tooltipContent(workspace, clients, windowCount)
        };
    }

    // The monitor a workspace lives on, in the logical pixels client positions use:
    // divided by its scale, and turned on its side when rotated. Null when unknown.
    function monitorBox(workspace) {
        const id = Number(workspace.monitorID);

        for (const monitor of rawMonitors) {
            if (!monitor || Number(monitor.id) !== id)
                continue;

            const scale = Number(monitor.scale) > 0 ? Number(monitor.scale) : 1;
            const turned = Number(monitor.transform) % 2 === 1;
            const width = Number(monitor.width) / scale;
            const height = Number(monitor.height) / scale;

            return {
                x: Number(monitor.x),
                y: Number(monitor.y),
                width: turned ? height : width,
                height: turned ? width : height
            };
        }
        return null;
    }

    function clientsByWorkspaceName() {
        const result = {};

        for (let index = 0; index < rawClients.length; index++) {
            const client = rawClients[index];
            const workspace = client && client.workspace ? client.workspace : null;
            const name = workspace && workspace.name ? String(workspace.name) : "";

            if (name.length === 0)
                continue;

            if (!result[name])
                result[name] = [];

            result[name].push(client);
        }

        return result;
    }

    function isActiveWorkspace(workspace) {
        const id = Number(workspace.id || 0);

        // Named workspaces have no id, so two missing ids are not a match.
        return String(workspace.name || "") === String(activeWorkspace.name || "") || id > 0 && id === Number(activeWorkspace.id || 0);
    }

    function isSpecialWorkspace(workspace) {
        return /^special(:|$)/.test(String(workspace.name || ""));
    }

    function isNamedWorkspace(workspace) {
        return !isSpecialWorkspace(workspace) && !/^\d*$/.test(String(workspace.name || ""));
    }

    function specialWorkspaceName(name) {
        return String(name || "").replace(/^special:/, "");
    }

    function activeSpecialFromMonitors(monitors) {
        for (let index = 0; index < monitors.length; index++) {
            const monitor = monitors[index];
            const specialWorkspace = monitor && monitor.specialWorkspace ? monitor.specialWorkspace : null;
            const name = specialWorkspace && specialWorkspace.name ? specialWorkspaceName(specialWorkspace.name) : "";

            if (name.length > 0)
                return name;
        }

        return "";
    }

    function displayName(workspace) {
        const name = String(workspace.name || workspace.id || "");

        return isSpecialWorkspace(workspace) ? specialWorkspaceName(name) : name;
    }

    function tooltipTitle(workspace, windowCount) {
        const name = displayName(workspace);
        const prefix = isSpecialWorkspace(workspace) ? "Special " : "Workspace ";

        return prefix + name + " - " + windowCount + (windowCount === 1 ? " window" : " windows");
    }

    function tooltipContent(workspace, clients, windowCount) {
        if (clients.length === 0)
            return windowCount > 0 ? windowCount + " windows" : "No windows";

        const lines = [];
        const max = Math.min(clients.length, tooltipMaxWindows);

        for (let index = 0; index < max; index++) {
            const client = clients[index];
            const app = appLabel(client);
            const title = String(client.title || "").trim();

            lines.push(title.length > 0 ? app + " - " + title : app);
        }

        if (clients.length > max)
            lines.push("+" + (clients.length - max) + " more");

        return lines.join("\n");
    }

    function appLabel(client) {
        const text = String(client.class || client.initialClass || "Unknown").trim();
        const chromeMatch = text.match(/^chrome-[^-]+-(.+)$/);

        if (chromeMatch)
            return chromeMatch[1];

        if (text === "com.mitchellh.ghostty")
            return "ghostty";

        return text;
    }

    function appIconName(client, label) {
        const candidates = [
            label,
            client && client.class,
            client && client.initialClass,
            client && client.title,
            client && client.initialTitle
        ];

        for (let index = 0; index < candidates.length; index++) {
            const text = String(candidates[index] || "").trim().toLowerCase();
            const alias = appIconAliases[text];

            if (alias)
                return alias;
        }

        const text = String(label || "application-x-executable-symbolic").toLowerCase();

        if (text === "ghostty")
            return "com.mitchellh.ghostty";

        return text;
    }

    function appGroups(clients) {
        const groupsByKey = {};
        const groups = [];

        for (let index = 0; index < clients.length; index++) {
            const client = clients[index];
            const label = appLabel(client);
            const key = label.toLowerCase();

            if (!groupsByKey[key]) {
                groupsByKey[key] = {
                    label: label,
                    iconName: appIconName(client, label),
                    count: 0,
                    firstClient: client
                };
                groups.push(groupsByKey[key]);
            }

            groupsByKey[key].count++;
        }

        return groups.sort((left, right) => {
            if (left.count !== right.count)
                return right.count - left.count;

            return left.label.localeCompare(right.label);
        });
    }

    function parseJsonArray(text, fallback) {
        try {
            const value = JSON.parse(String(text || "[]"));
            return Array.isArray(value) ? value : fallback;
        } catch (error) {
            warn("Workspace JSON parse error:", error);
            return fallback;
        }
    }

    function parseJsonObject(text, fallback) {
        try {
            const value = JSON.parse(String(text || "{}"));
            return value && typeof value === "object" && !Array.isArray(value) ? value : fallback;
        } catch (error) {
            warn("Active workspace JSON parse error:", error);
            return fallback;
        }
    }

    function warn() {
        (log || fallbackLog).warn.apply(log || fallbackLog, arguments);
    }

    Component.onCompleted: refresh()
}
