import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: rootTriage

    required property QtObject theme
    property bool open: false
    property var updaterService: null
    // "page" (full screen, the default) or "window"; Ctrl+Enter swaps and remembers.
    readonly property string mode: theme.config.choice("triage.mode", "page", ["page", "window"])
    readonly property bool panelLoaded: mode === "page" && (open || closeTimer.running)
    readonly property alias service: triageService

    TriageService {
        id: triageService

        theme: rootTriage.theme
    }

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-triage"

        function toggle() {
            rootTriage.toggle();
        }

        function showMe() {
            rootTriage.show();
        }

        function hideMe() {
            rootTriage.hide();
        }

        function refresh() {
            rootTriage.refresh();
        }

        function showUpdates() {
            rootTriage.showUpdates();
        }

        function showPackage(packageName: string) {
            rootTriage.showPackage(packageName);
        }

        function update() {
            rootTriage.startUpdates();
        }

        function toggleMode() {
            rootTriage.toggleMode();
        }
    }

    LazyLoader {
        active: rootTriage.open && rootTriage.mode === "window"

        TriageWindow {
            theme: rootTriage.theme
            service: triageService
            canUpdate: rootTriage.updaterService !== null

            onUpdateRequested: rootTriage.startUpdates()
            onModeToggleRequested: rootTriage.toggleMode()
            onCloseRequested: rootTriage.hide()
        }
    }

    LazyLoader {
        active: rootTriage.panelLoaded

        TriagePanel {
            theme: rootTriage.theme
            service: triageService
            panelOpen: rootTriage.open
            canUpdate: rootTriage.updaterService !== null

            onUpdateRequested: rootTriage.startUpdates()
            onModeToggleRequested: rootTriage.toggleMode()
            onCloseRequested: rootTriage.hide()
        }
    }

    Timer {
        id: closeTimer

        interval: rootTriage.theme.modules.triage.exitDuration + 40
        repeat: false
    }

    function show() {
        closeTimer.stop();
        triageService.refresh();
        open = true;
    }

    function showUpdates() {
        closeTimer.stop();
        triageService.activeDecisionFilter = "all";
        triageService.setCategory("updates");
        triageService.loadSummary();
        triageService.loadDecisions();
        triageService.loadEvents();
        open = true;
    }

    function showPackage(packageName) {
        closeTimer.stop();
        triageService.loadSummary();
        triageService.loadDecisions();
        triageService.loadEvents();
        triageService.focusPackage(packageName);
        open = true;
    }

    function startUpdates() {
        if (updaterService && updaterService.update) {
            updaterService.update();
            hide();
            return;
        }

        triageService.status = "updater is not connected";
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

    // The service keeps the category, filter, selection and note across the swap;
    // the frame (and what it had opened, like the command events) starts fresh.
    function toggleMode() {
        closeTimer.stop();
        theme.config.set("triage.mode", mode === "page" ? "window" : "page");
    }

    function refresh() {
        triageService.refresh();
    }
}
