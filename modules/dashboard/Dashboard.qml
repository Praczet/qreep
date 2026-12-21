import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: rootDashboard

    required property QtObject theme
    property QtObject weatherSource: null
    property bool open: false
    readonly property bool panelLoaded: open || closeTimer.running
    readonly property alias service: dashboardService

    DashboardService {
        id: dashboardService

        theme: rootDashboard.theme
    }

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-dashboard"

        function toggle() {
            rootDashboard.toggle();
        }

        function showMe() {
            rootDashboard.show();
        }

        function hideMe() {
            rootDashboard.hide();
        }

        function refresh() {
            rootDashboard.refresh();
        }
    }

    LazyLoader {
        id: panelLoader

        active: rootDashboard.panelLoaded

        DashboardPanel {
            theme: rootDashboard.theme
            service: dashboardService
            panelOpen: rootDashboard.open
            weatherSource: rootDashboard.weatherSource

            onCloseRequested: rootDashboard.hide()
        }
    }

    Timer {
        id: closeTimer

        interval: rootDashboard.theme.modules.dashboard.animationDuration + 40
        repeat: false
    }

    function show() {
        closeTimer.stop();
        dashboardService.reload();
        open = true;
    }

    function hide() {
        if (!open)
            return;

        closeTimer.restart();
        open = false;
    }

    function toggle() {
        if (open)
            hide();
        else
            show();
    }

    function refresh() {
        dashboardService.reload();
    }
}
