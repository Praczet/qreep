import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "../../core" as Core

// Hyprland's windows by workspace, which one is chosen, and going there. KIP's /win uses
// the icons, previews and focusClientObject too.
QtObject {
    id: rootExposeService

    property QtObject theme
    property QtObject log
    // [{ id, name, title, hint, current, screen: { x, y, width, height }, clients }]
    property var workspaces: []
    property string currentWorkspaceName: ""
    // The workspace the map is zooming into on its way out. Empty: back where you were.
    property string leavingTo: ""
    property string selectedAddress: ""
    property string searchQuery: ""
    property string wallpaperSource: ""
    property bool waitingForOpen: false
    property var clientsAnswer: null
    property var monitorsAnswer: null
    property var dispatchQueue: []
    readonly property int matchCount: allClients().filter(client => matches(client, searchQuery)).length

    signal openReady

    readonly property Core.Log fallbackLog: Core.Log {}

    readonly property Process clientsRunner: Process {
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                rootExposeService.clientsAnswer = rootExposeService.parse(text);
                rootExposeService.rebuild();
            }
        }
    }

    readonly property Process monitorsRunner: Process {
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                rootExposeService.monitorsAnswer = rootExposeService.parse(text);
                rootExposeService.rebuild();
            }
        }
    }

    readonly property Process dispatchRunner: Process {
        onExited: exitCode => {
            if (exitCode !== 0)
                (rootExposeService.log || rootExposeService.fallbackLog).warn("Expose: Hyprland refused", command.join(" "));
            rootExposeService.runNextDispatch();
        }
    }

    readonly property FileView wallpaperFile: FileView {
        path: rootExposeService.theme ? rootExposeService.theme.modules.wallpaper.currentWallpaperFile : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }

    function refresh() {
        clientsAnswer = null;
        monitorsAnswer = null;
        clientsRunner.running = true;
        monitorsRunner.running = true;
    }

    function refreshForOpen() {
        const wallpaper = wallpaperFile.text().trim();

        // wildpaper repaints the same file all day. The fragment makes it a new picture.
        wallpaperSource = wallpaper.length > 0 ? "file://" + wallpaper + "#" + Date.now() : "";
        searchQuery = "";
        leavingTo = "";
        waitingForOpen = true;
        refresh();
    }

    function parse(text) {
        try {
            const value = JSON.parse(text);

            return Array.isArray(value) ? value : [];
        } catch (error) {
            (log || fallbackLog).warn("Expose: hyprctl did not answer with JSON:", error);
            return [];
        }
    }

    function rebuild() {
        if (clientsAnswer === null || monitorsAnswer === null)
            return;

        const focused = monitorsAnswer.find(monitor => monitor.focused) || monitorsAnswer[0];
        const byName = {};

        if (!focused) {
            waitingForOpen = false;
            return;
        }

        currentWorkspaceName = focused.specialWorkspace && focused.specialWorkspace.name || focused.activeWorkspace.name;
        // The workspaces you look at are on the map even when they are empty.
        for (const monitor of monitorsAnswer)
            workspaceFor(byName, monitor.activeWorkspace, monitor);
        for (const client of clientsAnswer) {
            // Tabs behind the front one count as hidden, and are exactly what gets lost.
            if (!client.address || client.mapped === false || (client.hidden && (client.grouped || []).length < 2))
                continue;

            const monitor = monitorsAnswer.find(item => item.id === client.monitor) || focused;

            workspaceFor(byName, client.workspace, monitor).clients.push(normalizeClient(client));
        }

        workspaces = Object.values(byName).sort((left, right) => rank(left) - rank(right) || left.name.localeCompare(right.name));
        if (waitingForOpen) {
            const recent = allClients().sort((left, right) => left.recency - right.recency);
            const current = recent.length > 1 ? recent[1] : recent[0];

            // The window before this one, so SUPER+Tab, Enter goes back and forth.
            selectedAddress = current ? current.address : "";
            waitingForOpen = false;
            openReady();
        } else if (!selectedClient()) {
            selectBestMatch();
        }
    }

    // Numbers first, then names, then the drawers.
    function rank(workspace) {
        return workspace.name.startsWith("special:") ? 100000 : workspace.id > 0 ? workspace.id : 50000;
    }

    function workspaceFor(byName, workspace, monitor) {
        const name = String(workspace.name);

        if (!byName[name]) {
            const turned = monitor.transform % 2 === 1;

            byName[name] = {
                id: Number(workspace.id || 0),
                name: name,
                title: workspaceTitle(name),
                hint: name === "special:magic" ? "SUPER+S opens it" : name === "special:mini" ? "SUPER+M opens it" : "",
                current: name === currentWorkspaceName,
                screen: {
                    x: monitor.x,
                    y: monitor.y,
                    width: (turned ? monitor.height : monitor.width) / monitor.scale,
                    height: (turned ? monitor.width : monitor.height) / monitor.scale
                },
                clients: []
            };
        }
        return byName[name];
    }

    function workspaceTitle(name) {
        if (name === "special:magic")
            return "Scratchpad";
        if (name === "special:mini")
            return "Minimized";
        return name.replace(/^special:/, "");
    }

    function normalizeClient(client) {
        const group = client.grouped || [];

        return {
            address: client.address,
            title: String(client.title || "").trim(),
            className: String(client.class || client.initialClass || ""),
            appLabel: appLabel(client),
            workspaceId: Number(client.workspace.id || 0),
            workspaceName: String(client.workspace.name),
            at: client.at,
            size: client.size,
            floating: client.floating === true,
            tabs: group.length,
            tab: Math.max(0, group.indexOf(client.address)),
            recency: client.focusHistoryID,
            previewSource: previewSourceForClient(client)
        };
    }

    // Hyprland tells Quickshell the address of each window, so this never guesses.
    function previewSourceForClient(client) {
        const address = String(client.address || "").replace(/^0x/, "");
        const toplevel = Hyprland.toplevels.values.find(item => item.address === address);

        return toplevel ? toplevel.wayland : null;
    }

    function allClients() {
        return workspaces.reduce((all, workspace) => all.concat(workspace.clients), []);
    }

    function clientByAddress(address) {
        return allClients().find(client => client.address === address) || null;
    }

    function selectedClient() {
        return clientByAddress(selectedAddress);
    }

    function selectAddress(address) {
        selectedAddress = String(address || "");
    }

    function selectNext(step) {
        const found = allClients().filter(client => matches(client, searchQuery));

        if (found.length > 0)
            selectAddress(found[(found.findIndex(client => client.address === selectedAddress) + step + found.length) % found.length].address);
    }

    // query is an argument so bindings notice it change.
    function matches(client, query) {
        const text = [client.title, client.className, client.appLabel, workspaceTitle(client.workspaceName)].join(" ").toLowerCase();

        return query.toLowerCase().split(/\s+/).every(word => text.includes(word));
    }

    function setSearchQuery(value) {
        if (searchQuery === value)
            return;

        searchQuery = value;
        selectBestMatch();
    }

    // Stay if the chosen one still fits; otherwise the one you used last.
    function selectBestMatch() {
        const selected = selectedClient();

        if (selected && matches(selected, searchQuery))
            return;

        const found = allClients().filter(client => matches(client, searchQuery)).sort((left, right) => left.recency - right.recency);

        selectedAddress = found.length > 0 ? found[0].address : "";
    }

    // Workspace switch and focus in one go, for KIP.
    function focusClientObject(client) {
        if (client && client.address)
            dispatch([workspaceRequest(client), focusRequest(client)]);
    }

    function switchWorkspace(client) {
        if (client.workspaceName !== currentWorkspaceName)
            dispatch([workspaceRequest(client)]);
    }

    function focusWindow(client) {
        dispatch([focusRequest(client)]);
    }

    // Also the way back for a window that sits outside the screen.
    function bringClient(client) {
        const window = "address:" + client.address;
        const requests = [];

        if (client.workspaceName !== currentWorkspaceName) {
            const target = /^\d+$|^special:/.test(currentWorkspaceName) ? currentWorkspaceName : "name:" + currentWorkspaceName;

            requests.push(Hyprland.usingLua ? "hl.dsp.window.move({ workspace = " + quote(target) + ", window = " + quote(window) + " })" : ["movetoworkspacesilent", target + "," + window]);
        }
        requests.push(focusRequest(client));
        if (client.floating)
            requests.push(Hyprland.usingLua ? "hl.dsp.window.center({ window = " + quote(window) + " })" : ["centerwindow"]);
        dispatch(requests);
    }

    function workspaceRequest(client) {
        const name = String(client.workspaceName || "");

        if (name.startsWith("special:"))
            return Hyprland.usingLua ? "hl.dsp.workspace.toggle_special(" + quote(name.slice(8)) + ")" : ["togglespecialworkspace", name.slice(8)];

        const target = client.workspaceId > 0 ? String(client.workspaceId) : "name:" + name;

        return Hyprland.usingLua ? "hl.dsp.focus({ workspace = " + quote(target) + " })" : ["workspace", target];
    }

    function focusRequest(client) {
        const window = "address:" + client.address;

        return Hyprland.usingLua ? "hl.dsp.focus({ window = " + quote(window) + " })" : ["focuswindow", window];
    }

    function quote(value) {
        return "\"" + String(value).replace(/\\/g, "\\\\").replace(/"/g, "\\\"") + "\"";
    }

    function dispatch(requests) {
        dispatchQueue = dispatchQueue.concat(requests);
        if (!dispatchRunner.running)
            runNextDispatch();
    }

    function runNextDispatch() {
        if (dispatchQueue.length === 0)
            return;

        dispatchRunner.command = ["hyprctl", "dispatch"].concat(dispatchQueue[0]);
        dispatchQueue = dispatchQueue.slice(1);
        dispatchRunner.running = true;
    }

    function iconSource(client) {
        const entry = DesktopEntries.heuristicLookup(client.className);
        const icon = entry && entry.icon ? String(entry.icon) : appIconName(client);

        return icon.startsWith("/") ? "file://" + icon : Quickshell.iconPath(icon, "application-x-executable");
    }

    function appIconName(client) {
        const label = appLabel(client).toLowerCase();

        if (label === "ghostty")
            return "com.mitchellh.ghostty";
        if (label === "whatsapp web")
            return "whatsapp-symbolic";
        if (label === "zen" || label === "zen browser")
            return "app.zen_browser.zen";
        // The dev servers' own kitty windows.
        if (label === "vites")
            return "kitty";
        return label;
    }

    function appLabel(client) {
        const title = String(client && client.title || "").trim();
        const text = String(client && (client.class || client.className || client.initialClass) || "Unknown").trim();

        if (title.length > 0 && /^chrome-[^-]+-(.+)$/.test(text))
            return title;
        if (text === "com.mitchellh.ghostty")
            return "ghostty";
        return text.length > 0 ? text : "Unknown";
    }
}
