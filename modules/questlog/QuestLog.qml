import QtQuick
import QtQml.Models
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Watches the QuestLog files of the Places projects, for the pill in the bar and for the
// journal. Reads one again only when it changes, and never writes any.
Scope {
    id: rootQuestLog

    required property QtObject theme
    required property QtObject placesService
    property QtObject placesController: null
    property bool open: false
    property var targetScreen: null
    // Where the journal opens: { project, quest } ids, or null for the first card.
    property var wanted: null

    readonly property var projects: placesService.projects.filter(project => project.kind === "project")
    property int revision: 0
    readonly property var sources: {
        revision;
        return Array.from({ length: files.count }, (_, index) => files.objectAt(index)).filter(source => source !== null);
    }
    readonly property bool ready: sources.length === projects.length && sources.every(source => source.snapshot !== null || source.missing || !source.problem.startsWith("Looking"))
    // [{ id, name, snapshot }], and the sentences about files that could not be read.
    readonly property var logs: ready ? sources.map(source => ({ id: source.project.id, name: source.project.name, snapshot: source.snapshot })) : []
    readonly property var problems: ready ? sources.filter(source => source.problem.length > 0 && !source.missing).map(source => source.project.name + ": " + source.problem) : []

    readonly property QtObject numbers: QuestLogNumbers {}
    readonly property var totals: numbers.totals(logs, Date.now())
    readonly property var latest: numbers.latest(logs)
    // What was just finished, for a few seconds.
    property string news: ""
    property var before: null

    onLogsChanged: {
        const after = numbers.progress(logs);
        const text = before ? numbers.news(before, after, numbers.latest(logs)?.project ?? "") : "";

        // Not ready is not "everything is gone".
        if (ready)
            before = after;
        if (text.length > 0) {
            news = text;
            newsTimer.restart();
        }
    }

    onOpenChanged: {
        if (!open)
            closeTimer.restart();
    }

    IpcHandler {
        target: "qreep-questlog"

        function toggle(): void {
            if (rootQuestLog.open)
                rootQuestLog.open = false;
            else
                rootQuestLog.show(null);
        }

        function showMe(): void {
            rootQuestLog.show(null);
        }

        function hideMe(): void {
            rootQuestLog.open = false;
        }
    }

    Instantiator {
        id: files

        model: rootQuestLog.projects
        onObjectAdded: rootQuestLog.revision++
        onObjectRemoved: rootQuestLog.revision++

        delegate: QuestLogSource {
            required property var modelData
            readonly property var project: modelData

            projectPath: modelData.path
        }
    }

    Timer {
        id: newsTimer

        interval: rootQuestLog.theme.modules.questlog.newsDuration
        onTriggered: rootQuestLog.news = ""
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
            controller: rootQuestLog

            onCloseRequested: rootQuestLog.open = false
            onProjectRequested: id => {
                rootQuestLog.open = false;
                if (rootQuestLog.placesController)
                    rootQuestLog.placesController.showProject(id);
            }
        }
    }

    function show(quest): void {
        // A QuestLog may have appeared since the last slow look.
        for (const source of sources.filter(source => source.missing))
            source.refresh();
        wanted = quest;
        targetScreen = Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name) || Quickshell.screens[0] || null;
        open = true;
    }

    function showLatest(): void {
        show(latest ? { project: latest.project, quest: latest.quest.id } : null);
    }
}
