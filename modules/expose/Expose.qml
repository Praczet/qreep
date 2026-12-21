import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Scope {
    id: rootExpose

    required property QtObject theme
    property bool open: false
    // What happens once the zoom is over: { client, bring }.
    property var pending: null
    property var targetScreen: null
    readonly property bool panelLoaded: open || closeTimer.running
    readonly property alias service: exposeService

    ExposeService {
        id: exposeService

        theme: rootExpose.theme

        onOpenReady: rootExpose.open = true
    }

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-expose"

        function toggle() {
            rootExpose.toggle();
        }

        function showMe() {
            rootExpose.show();
        }

        function hideMe() {
            rootExpose.hide();
        }

        function refresh() {
            exposeService.refresh();
        }
    }

    LazyLoader {
        active: rootExpose.panelLoaded

        ExposePanel {
            theme: rootExpose.theme
            service: exposeService
            panelOpen: rootExpose.open
            screen: rootExpose.targetScreen

            onCloseRequested: rootExpose.hide()
            onActivateRequested: (client, bring) => rootExpose.activate(client, bring)
            onWorkspaceRequested: workspace => rootExpose.goTo(workspace)
        }
    }

    Timer {
        id: closeTimer

        interval: rootExpose.theme.modules.expose.zoomDuration + 20
        onTriggered: {
            // The panel must be gone first: it holds the keyboard until then.
            if (rootExpose.pending)
                focusTimer.start();
        }
    }

    Timer {
        id: focusTimer

        interval: 30
        onTriggered: {
            const pending = rootExpose.pending;

            rootExpose.pending = null;
            if (pending.bring)
                exposeService.bringClient(pending.client);
            else
                exposeService.focusWindow(pending.client);
        }
    }

    function show() {
        closeTimer.stop();
        focusTimer.stop();
        pending = null;
        targetScreen = Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name) || Quickshell.screens[0] || null;
        exposeService.refreshForOpen();
    }

    function hide() {
        if (!open)
            return;

        exposeService.leavingTo = "";
        close();
    }

    function close() {
        closeTimer.restart();
        open = false;
    }

    // The workspace switches under the map while the map zooms into it, so the two meet.
    function activate(client, bring) {
        if (!open || !client)
            return;

        pending = { client: client, bring: bring };
        exposeService.leavingTo = bring ? "" : client.workspaceName;
        if (!bring)
            exposeService.switchWorkspace(client);
        close();
    }

    function goTo(workspace) {
        if (!open)
            return;

        exposeService.leavingTo = workspace.name;
        exposeService.switchWorkspace({ workspaceId: workspace.id, workspaceName: workspace.name });
        close();
    }

    function toggle() {
        if (open)
            hide();
        else
            show();
    }
}
