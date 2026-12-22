import QtQuick
import Quickshell

Scope {
    id: rootUpchecker

    required property QtObject theme
    required property QtObject log
    property var triageController: null
    property bool open: false
    // Stays true while the panel plays its way out, so it is not destroyed mid-motion.
    property bool loaded: false
    readonly property alias service: upcheckerService

    UpcheckerService {
        id: upcheckerService

        log: rootUpchecker.log
        updateTerminalCommand: rootUpchecker.theme.modules.bar.upchecker.updateTerminalCommand
        updateCommand: rootUpchecker.theme.modules.bar.upchecker.updateCommand
        restartCheckCommand: rootUpchecker.theme.modules.bar.upchecker.restartCheckCommand
        restartCheckTimezone: rootUpchecker.theme.modules.bar.upchecker.restartCheckTimezone
        restartSessionPackages: rootUpchecker.theme.modules.bar.upchecker.restartSessionPackages
        restartRebootPackages: rootUpchecker.theme.modules.bar.upchecker.restartRebootPackages
    }

    LazyLoader {
        id: panelLoader

        active: rootUpchecker.loaded

        UpcheckerPanel {
            theme: rootUpchecker.theme
            service: upcheckerService
            triageController: rootUpchecker.triageController
            open: rootUpchecker.open

            onCloseRequested: rootUpchecker.hide()
        }
    }

    Timer {
        id: closeTimer

        interval: rootUpchecker.theme.modules.bar.upchecker.exitDuration + 40
        onTriggered: {
            if (!rootUpchecker.open)
                rootUpchecker.loaded = false;
        }
    }

    Connections {
        target: upcheckerService

        function onToggleRequested() {
            rootUpchecker.toggle();
        }

        function onUpdateRequested() {
            rootUpchecker.hide();
        }
    }

    function show() {
        if (open)
            return;

        upcheckerService.refresh();
        refreshTriageDecisions();
        closeTimer.stop();
        loaded = true;
        open = true;
    }

    // The timer first: with `open` cleared before it, the loader could drop the panel
    // before its exit has played.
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
        upcheckerService.refresh();
        refreshTriageDecisions();
    }

    function refreshTriageDecisions() {
        if (triageController && triageController.service && triageController.service.loadDecisions)
            triageController.service.loadDecisions();
    }
}
