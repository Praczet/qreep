import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../resume" as ResumeModule
import "../../components" as Components

// All projects with something to do, on one page: three numbers, and a card each.
PanelWindow {
    id: rootQuestLogJournal

    required property QtObject theme
    required property QtObject controller

    readonly property QtObject qt: theme.modules.questlog
    readonly property QtObject counting: controller.numbers
    readonly property bool open: controller.open
    readonly property bool ready: controller.ready
    readonly property var cards: counting.cards(controller.logs)
    readonly property var totals: controller.totals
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
    mask: open ? null : passThrough

    // While it leaves, clicks and the keyboard go to whatever is underneath.
    Region {
        id: passThrough
    }

    onOpenChanged: presence = open && ready ? 1 : 0
    onReadyChanged: presence = open && ready ? 1 : 0
    // The first frame is empty on purpose, or there is nothing to fade from.
    Component.onCompleted: Qt.callLater(() => {
        goToWanted();
        presence = open && ready ? 1 : 0;
    })

    // Linear on purpose: the entrance shapes each piece with its own curve.
    Behavior on presence {
        NumberAnimation {
            duration: rootQuestLogJournal.open ? rootQuestLogJournal.qt.enterDuration : rootQuestLogJournal.qt.exitDuration
        }
    }

    // Slots, earliest first: three numbers, a card per project, the footer.
    readonly property int firstCard: 3
    readonly property Components.QreepEntrance entrance: Components.QreepEntrance {
        presence: rootQuestLogJournal.presence
        leaving: !rootQuestLogJournal.open
        slots: rootQuestLogJournal.firstCard + rootQuestLogJournal.cards.length + 1
    }

    ResumeModule.ResumeText {
        id: phrases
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
        opacity: rootQuestLogJournal.entrance.backdrop()
        blurEnabled: true
        blur: 1
        blurMax: 48
        autoPaddingEnabled: false
    }

    Rectangle {
        anchors.fill: parent
        color: rootQuestLogJournal.qt.scrimColor
        opacity: rootQuestLogJournal.entrance.backdrop()
    }

    MouseArea {
        anchors.fill: parent
        onClicked: rootQuestLogJournal.closeRequested()
    }

    Column {
        anchors.centerIn: parent
        spacing: 56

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
                    required property int index

                    opacity: rootQuestLogJournal.entrance.shown(index)
                    transform: Translate {
                        y: -rootQuestLogJournal.entrance.rise(index) / 2
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: rootQuestLogJournal.entrance.count(parent.modelData.value, parent.index)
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
                    numbers: rootQuestLogJournal.counting
                    wording: phrases
                    card: modelData
                    height: rootQuestLogJournal.qt.cardHeight
                    wide: index === rootQuestLogJournal.selectedIndex
                    opacity: rootQuestLogJournal.entrance.shown(rootQuestLogJournal.firstCard + index)
                    scale: rootQuestLogJournal.entrance.scale(rootQuestLogJournal.firstCard + index)
                    transform: Translate {
                        y: rootQuestLogJournal.entrance.rise(rootQuestLogJournal.firstCard + index)
                    }
                    questIndex: rootQuestLogJournal.questIndexes[modelData.id] ?? 0

                    onChosen: rootQuestLogJournal.selectedId = modelData.id
                    onOpened: rootQuestLogJournal.projectRequested(modelData.id)
                    onTurned: step => rootQuestLogJournal.turn(step)
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            opacity: rootQuestLogJournal.entrance.shown(rootQuestLogJournal.firstCard + rootQuestLogJournal.cards.length)
            text: rootQuestLogJournal.controller.problems.length > 0 ? rootQuestLogJournal.controller.problems.join("\n") : rootQuestLogJournal.cards.length === 0 ? "No active quests in the projects from Places." : "←→ project   ↑↓ quest   Enter open in Places   Esc"
            textFormat: Text.PlainText
            color: rootQuestLogJournal.controller.problems.length > 0 ? rootQuestLogJournal.qt.waitingColor : rootQuestLogJournal.qt.dimColor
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

    function goToWanted() {
        const wanted = controller.wanted;
        const card = wanted ? cards.find(item => item.id === wanted.project) : null;

        if (!card)
            return;
        selectedId = card.id;
        questIndexes = { [card.id]: Math.max(0, card.quests.findIndex(quest => quest.id === wanted.quest)) };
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
