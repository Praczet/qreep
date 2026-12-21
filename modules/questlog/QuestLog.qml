import QtQuick
import QtCore
import QtQml.Models
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Scope {
    id: rootQuestLog

    required property QtObject theme
    required property QtObject placesService
    property QtObject placesController: null
    property bool journalOpen: false
    readonly property var projects: placesService.projects.filter(project => project.kind === "project")
    readonly property var openIds: Array.from({ length: previews.count }, (_, index) => previews.get(index).projectId)
    property string pickerScreen: ""
    property bool picking: false

    ListModel { id: previews }

    Settings {
        id: positions
        location: "file://" + Quickshell.env("HOME") + "/.config/quickshell/qreep-questlog.ini"
        category: "questlog"
    }

    IpcHandler {
        target: "qreep-questlog"

        function toggle(): void {
            if (rootQuestLog.picking)
                rootQuestLog.picking = false;
            else
                rootQuestLog.pick();
        }

        function journal(): void { rootQuestLog.journalOpen = !rootQuestLog.journalOpen; }
        function showMe(): void { rootQuestLog.pick(); }
        function showProject(id: string): string { return rootQuestLog.openProject(id); }
        function hideProject(id: string): void { rootQuestLog.closeProject(id); }
        function hideMe(): void {
            rootQuestLog.picking = false;
            rootQuestLog.journalOpen = false;
            previews.clear();
        }
    }

    LazyLoader {
        active: rootQuestLog.picking && Quickshell.screens.length > 0

        QuestLogPicker {
            theme: rootQuestLog.theme
            screen: rootQuestLog.screenFor(rootQuestLog.pickerScreen)
            projects: rootQuestLog.projects
            openIds: rootQuestLog.openIds
            problem: rootQuestLog.placesService.configError

            onCloseRequested: rootQuestLog.picking = false
            onProjectToggled: id => {
                if (rootQuestLog.openIds.includes(id))
                    rootQuestLog.closeProject(id);
                else
                    rootQuestLog.openProject(id);
            }
        }
    }

    onJournalOpenChanged: {
        if (!journalOpen)
            journalCloseTimer.restart();
    }

    Timer {
        id: journalCloseTimer

        interval: rootQuestLog.theme.modules.questlog.animationDuration + 40
    }

    LazyLoader {
        active: (rootQuestLog.journalOpen || journalCloseTimer.running) && Quickshell.screens.length > 0

        QuestLogJournal {
            theme: rootQuestLog.theme
            screen: rootQuestLog.screenFor(rootQuestLog.focusedScreen())
            projects: rootQuestLog.projects
            open: rootQuestLog.journalOpen

            onCloseRequested: rootQuestLog.journalOpen = false
            onProjectRequested: id => {
                rootQuestLog.journalOpen = false;
                if (rootQuestLog.placesController)
                    rootQuestLog.placesController.showProject(id);
            }
        }
    }

    Instantiator {
        model: previews

        delegate: LazyLoader {
            id: previewLoader

            required property string projectId
            required property int index
            property int initialSlot: 0
            readonly property var project: rootQuestLog.projects.find(entry => entry.id === projectId)
            property var position: rootQuestLog.savedPosition(projectId)
            property string monitorName
            Component.onCompleted: {
                monitorName = position.monitor || rootQuestLog.focusedScreen();
                initialSlot = index;
            }
            property bool rebuilding: false

            active: Quickshell.screens.length > 0 && !!project && !rebuilding

            QuestLogPanel {
                theme: rootQuestLog.theme
                project: previewLoader.project
                screen: rootQuestLog.screenFor(previewLoader.monitorName)
                savedPosition: previewLoader.position
                stackIndex: previewLoader.initialSlot

                onCloseRequested: rootQuestLog.closeProject(previewLoader.projectId)
                onPositionSaved: (x, y) => {
                    const placement = { x: x, y: y, monitor: screen.name };
                    previewLoader.position = placement;
                    previewLoader.monitorName = placement.monitor;
                    positions.setValue("project-" + encodeURIComponent(previewLoader.projectId), JSON.stringify(placement));
                    positions.sync();
                }
                onClosed: {
                    previewLoader.rebuilding = true;
                    rebuildTimer.restart();
                }
            }

            property Timer rebuildTimer: Timer {
                interval: 150
                onTriggered: previewLoader.rebuilding = false
            }
        }
    }

    function savedPosition(id: string): var {
        try {
            return JSON.parse(positions.value("project-" + encodeURIComponent(id), "{}")) || {};
        } catch (error) {
            return {};
        }
    }

    function focusedScreen(): string {
        return Hyprland.focusedMonitor?.name || Quickshell.screens[0]?.name || "";
    }

    function screenFor(name: string): ShellScreen {
        return Quickshell.screens.find(screen => screen.name === name) || Quickshell.screens[0] || null;
    }

    function pick(): void {
        pickerScreen = focusedScreen();
        picking = true;
    }

    function openProject(id: string): string {
        if (!projects.some(project => project.id === id))
            return "Unknown Places project: " + id;
        if (!openIds.includes(id))
            previews.append({ projectId: id });
        return "Showing " + id;
    }

    function closeProject(id: string): void {
        const index = openIds.indexOf(id);
        if (index >= 0)
            previews.remove(index);
    }
}
