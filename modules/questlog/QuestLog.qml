import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Opens the quest journal. The QuestLog files are read only while it is open.
Scope {
    id: rootQuestLog

    required property QtObject theme
    required property QtObject placesService
    property QtObject placesController: null
    property bool open: false
    property var targetScreen: null

    IpcHandler {
        target: "qreep-questlog"

        function toggle(): void {
            if (rootQuestLog.open)
                rootQuestLog.open = false;
            else
                rootQuestLog.show();
        }

        function showMe(): void {
            rootQuestLog.show();
        }

        function hideMe(): void {
            rootQuestLog.open = false;
        }
    }

    onOpenChanged: {
        if (!open)
            closeTimer.restart();
    }

    Timer {
        id: closeTimer

        interval: rootQuestLog.theme.modules.questlog.animationDuration + 40
    }

    LazyLoader {
        active: rootQuestLog.open || closeTimer.running

        QuestLogJournal {
            theme: rootQuestLog.theme
            screen: rootQuestLog.targetScreen
            projects: rootQuestLog.placesService.projects.filter(project => project.kind === "project")
            open: rootQuestLog.open

            onCloseRequested: rootQuestLog.open = false
            onProjectRequested: id => {
                rootQuestLog.open = false;
                if (rootQuestLog.placesController)
                    rootQuestLog.placesController.showProject(id);
            }
        }
    }

    function show(): void {
        targetScreen = Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name) || Quickshell.screens[0] || null;
        open = true;
    }
}
