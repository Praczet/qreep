import QtQuick
import QtQuick.Effects
import QtQml.Models
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../resume" as ResumeModule

// All projects with something to do, on one page: three numbers, and a card each.
PanelWindow {
    id: rootQuestLogJournal

    required property QtObject theme
    required property var projects
    required property bool open

    readonly property QtObject qt: theme.modules.questlog
    property int revision: 0
    readonly property var sources: {
        revision;
        return Array.from({ length: files.count }, (_, index) => files.objectAt(index)).filter(source => source !== null);
    }
    // Wait for all of them, or the cards arrive one by one and shove each other around.
    readonly property bool ready: sources.length === projects.length && sources.every(source => source.snapshot !== null || source.missing || !source.problem.startsWith("Looking"))
    readonly property var logs: ready ? sources.map(source => ({ id: source.project.id, name: source.project.name, snapshot: source.snapshot })) : []
    readonly property var cards: counting.cards(logs)
    readonly property var totals: counting.totals(logs, Date.now())
    readonly property var broken: ready ? sources.filter(source => source.problem.length > 0 && !source.missing) : []
    property string selectedId: ""
    readonly property int selectedIndex: Math.max(0, cards.findIndex(card => card.id === selectedId))
    // Which quest each project shows.
    property var questIndexes: ({})
    property real presence: 0

    signal closeRequested
    signal projectRequested(string id)

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.namespace: "qreep-questlog-journal"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    onOpenChanged: presence = open && ready ? 1 : 0
    onReadyChanged: presence = open && ready ? 1 : 0

    Behavior on presence {
        NumberAnimation {
            duration: rootQuestLogJournal.qt.animationDuration
            easing.type: Easing.OutCubic
        }
    }

    QuestLogNumbers {
        id: counting
    }

    ResumeModule.ResumeText {
        id: phrases
    }

    Instantiator {
        id: files

        model: rootQuestLogJournal.projects
        onObjectAdded: rootQuestLogJournal.revision++
        onObjectRemoved: rootQuestLogJournal.revision++

        delegate: QuestLogSource {
            required property var modelData
            readonly property var project: modelData

            projectPath: modelData.path
        }
    }

    FileView {
        id: wallpaperFile

        path: rootQuestLogJournal.theme.modules.wallpaper.currentWallpaperFile
        blockLoading: true
        printErrors: false
    }

    Image {
        id: wallpaper

        anchors.fill: parent
        source: wallpaperFile.text().trim().length > 0 ? "file://" + wallpaperFile.text().trim() : ""
        cache: false
        sourceSize.width: 480
        fillMode: Image.PreserveAspectCrop
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: wallpaper
        opacity: rootQuestLogJournal.presence
        blurEnabled: true
        blur: 1
        blurMax: 48
        autoPaddingEnabled: false
    }

    Rectangle {
        anchors.fill: parent
        color: rootQuestLogJournal.qt.scrimColor
        opacity: rootQuestLogJournal.presence
    }

    MouseArea {
        anchors.fill: parent
        onClicked: rootQuestLogJournal.closeRequested()
    }

    Column {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: (1 - rootQuestLogJournal.presence) * 40
        spacing: 56
        opacity: rootQuestLogJournal.presence

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 110

            Repeater {
                model: [
                    { value: rootQuestLogJournal.totals.waiting, label: "waiting", tone: rootQuestLogJournal.qt.waitingColor },
                    { value: rootQuestLogJournal.totals.active, label: "active", tone: rootQuestLogJournal.qt.accentColor },
                    { value: rootQuestLogJournal.totals.finished, label: "finished in 7 days", tone: rootQuestLogJournal.qt.doneColor }
                ]

                Column {
                    required property var modelData

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: parent.modelData.value
                        color: parent.modelData.value > 0 ? parent.modelData.tone : rootQuestLogJournal.qt.dimColor
                        font.pixelSize: rootQuestLogJournal.qt.numberPixelSize
                        font.weight: Font.Light
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: parent.modelData.label
                        color: rootQuestLogJournal.qt.dimColor
                        font.pixelSize: rootQuestLogJournal.qt.captionPixelSize
                    }
                }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: rootQuestLogJournal.qt.gap

            Repeater {
                model: rootQuestLogJournal.cards

                QuestLogCard {
                    required property var modelData
                    required property int index

                    qt: rootQuestLogJournal.qt
                    numbers: counting
                    wording: phrases
                    card: modelData
                    height: rootQuestLogJournal.qt.cardHeight
                    wide: index === rootQuestLogJournal.selectedIndex
                    questIndex: rootQuestLogJournal.questIndexes[modelData.id] ?? 0

                    onChosen: rootQuestLogJournal.selectedId = modelData.id
                    onOpened: rootQuestLogJournal.projectRequested(modelData.id)
                    onTurned: step => rootQuestLogJournal.turn(step)
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: rootQuestLogJournal.broken.length > 0 ? rootQuestLogJournal.broken.map(source => source.project.name + ": " + source.problem).join("\n") : rootQuestLogJournal.cards.length === 0 ? "No active quests in the projects from Places." : "←→ project   ↑↓ quest   Enter open in Places   Esc"
            textFormat: Text.PlainText
            color: rootQuestLogJournal.broken.length > 0 ? rootQuestLogJournal.qt.waitingColor : rootQuestLogJournal.qt.dimColor
            font.pixelSize: rootQuestLogJournal.qt.captionPixelSize
        }
    }

    Shortcut {
        sequence: "Escape"
        onActivated: rootQuestLogJournal.closeRequested()
    }

    Shortcut {
        sequences: ["Right", "Tab"]
        onActivated: rootQuestLogJournal.move(1)
    }

    Shortcut {
        sequences: ["Left", "Shift+Tab"]
        onActivated: rootQuestLogJournal.move(-1)
    }

    Shortcut {
        sequence: "Down"
        onActivated: rootQuestLogJournal.turn(1)
    }

    Shortcut {
        sequence: "Up"
        onActivated: rootQuestLogJournal.turn(-1)
    }

    Shortcut {
        sequences: ["Return", "Enter"]
        onActivated: {
            if (rootQuestLogJournal.cards.length > 0)
                rootQuestLogJournal.projectRequested(rootQuestLogJournal.cards[rootQuestLogJournal.selectedIndex].id);
        }
    }

    function move(step) {
        if (cards.length > 0)
            selectedId = cards[(selectedIndex + step + cards.length) % cards.length].id;
    }

    function turn(step) {
        const card = cards[selectedIndex];

        if (card)
            questIndexes = Object.assign({}, questIndexes, { [card.id]: ((questIndexes[card.id] ?? 0) + step + card.quests.length) % card.quests.length });
    }
}
