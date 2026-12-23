import QtQuick
import Quickshell

// One normal Hyprland window for every task, so changing game does not forget
// where you put it. Ctrl+1-8 or the menu switch; the Ladder picks the game
// from how far the current word has climbed. Ctrl+Delete throws the card away,
// F1 shows the keys for whatever is on screen.
FloatingWindow {
    id: rootHabloWindow

    required property QtObject theme
    required property QtObject service
    required property bool panelOpen
    required property string task
    property string interfaceLanguage: "fr"
    // What the Ladder tab is showing. Changes with the word, never mid-round.
    property string ladderTask: "puzzle"
    property bool helpOpen: false

    signal closeRequested
    signal interfaceToggled
    signal taskRequested(string task)

    readonly property QtObject st: theme.modules.hablo
    readonly property var tabs: ["hangman", "puzzle", "cover", "definition", "cards", "ladder", "understand", "carnet"]
    readonly property string shownTask: task === "ladder" ? ladderTask : task
    readonly property bool audioLocked: panelLoader.item ? panelLoader.item.speechLocked === true : false
    readonly property int currentRung: service.card ? service.rungOf(service.card.word) : 0

    title: "Qreep Hablo"
    implicitWidth: st.windowWidth
    implicitHeight: st.windowHeight
    visible: panelOpen
    color: "transparent"
    surfaceFormat.opaque: false

    onClosed: rootHabloWindow.closeRequested()
    onTaskChanged: {
        helpOpen = false;
        applyLadder();
    }
    onHelpOpenChanged: {
        if (!helpOpen && panelLoader.item)
            panelLoader.item.forceActiveFocus();
    }

    Component.onCompleted: applyLadder()

    // Later, because the panel that just asked for the next word is still in
    // the middle of its function and would rather not be deleted yet.
    Connections {
        target: rootHabloWindow.service

        function onCardChanged() {
            Qt.callLater(rootHabloWindow.applyLadder);
        }

        function onRungsLoaded() {
            rootHabloWindow.applyLadder();
        }
    }

    function applyLadder() {
        if (task !== "ladder" || !service.card)
            return;

        const rung = service.rungOf(service.card.word);
        const top = service.rungTasks.length;

        if (rung >= top && service.cards.some(card => service.rungOf(card.word) < top)) {
            service.next();
            return;
        }

        const step = service.rungTasks[Math.min(rung, top - 1)];

        if (step.indexOf("puzzle:") === 0) {
            service.ladderPuzzleLevel = step.slice(7);
            ladderTask = "puzzle";
        } else {
            ladderTask = step;
        }
    }

    Shortcut {
        sequence: "F1"
        context: Qt.WindowShortcut
        onActivated: rootHabloWindow.helpOpen = !rootHabloWindow.helpOpen
    }

    Shortcut {
        sequence: "Ctrl+Space"
        context: Qt.WindowShortcut
        onActivated: rootHabloWindow.sayCurrent("word")
    }

    Shortcut {
        sequence: "Ctrl+Shift+Space"
        context: Qt.WindowShortcut
        onActivated: rootHabloWindow.sayCurrent("sentence")
    }

    Shortcut {
        sequence: "Ctrl+D"
        context: Qt.WindowShortcut
        onActivated: rootHabloWindow.sayCurrent("definition")
    }

    Shortcut {
        sequence: "Ctrl+L"
        context: Qt.WindowShortcut
        onActivated: rootHabloWindow.service.audio.toggleSlower()
    }

    // The bad card key: whatever card is on screen goes, and the game moves on.
    Shortcut {
        sequence: "Ctrl+Delete"
        context: Qt.WindowShortcut
        onActivated: {
            if (panelLoader.item && panelLoader.item.card)
                rootHabloWindow.service.throwCard(panelLoader.item.card.word);
        }
    }

    function sayCurrent(field) {
        const item = panelLoader.item;

        if (!item || !item.card)
            return;

        // A tab with its own fields (Lecture: the story) answers Ctrl+Space
        // with its first one, and locks it like any other clue.
        if (item.speechFields) {
            if (field === "word" && !audioLocked)
                service.audio.say(item.card[item.speechFields[0].field]);
            return;
        }

        if (field !== "word" && audioLocked)
            return;

        service.audio.say(item.card[field]);
    }

    Repeater {
        model: rootHabloWindow.tabs

        Item {
            id: tabShortcut

            required property string modelData
            required property int index

            Shortcut {
                sequence: "Ctrl+" + (tabShortcut.index + 1)
                context: Qt.WindowShortcut
                onActivated: rootHabloWindow.taskRequested(tabShortcut.modelData)
            }
        }
    }

    Component {
        id: hangmanPanel

        HabloHangmanPanel {
            theme: rootHabloWindow.theme
            service: rootHabloWindow.service
            interfaceLanguage: rootHabloWindow.interfaceLanguage

            onCloseRequested: rootHabloWindow.closeRequested()
        }
    }

    Component {
        id: puzzlePanel

        HabloPuzzlePanel {
            theme: rootHabloWindow.theme
            service: rootHabloWindow.service
            interfaceLanguage: rootHabloWindow.interfaceLanguage

            onCloseRequested: rootHabloWindow.closeRequested()
        }
    }

    Component {
        id: coverPanel

        HabloPanel {
            theme: rootHabloWindow.theme
            service: rootHabloWindow.service
            interfaceLanguage: rootHabloWindow.interfaceLanguage

            onCloseRequested: rootHabloWindow.closeRequested()
        }
    }

    Component {
        id: definitionPanel

        HabloDefinitionPanel {
            theme: rootHabloWindow.theme
            service: rootHabloWindow.service
            interfaceLanguage: rootHabloWindow.interfaceLanguage

            onCloseRequested: rootHabloWindow.closeRequested()
        }
    }

    Component {
        id: cardsPanel

        HabloCardsPanel {
            theme: rootHabloWindow.theme
            service: rootHabloWindow.service
            interfaceLanguage: rootHabloWindow.interfaceLanguage

            onCloseRequested: rootHabloWindow.closeRequested()
        }
    }

    Component {
        id: understandPanel

        HabloUnderstandPanel {
            theme: rootHabloWindow.theme
            service: rootHabloWindow.service
            interfaceLanguage: rootHabloWindow.interfaceLanguage

            onCloseRequested: rootHabloWindow.closeRequested()
        }
    }

    Component {
        id: carnetPanel

        HabloCarnetPanel {
            theme: rootHabloWindow.theme
            service: rootHabloWindow.service
            interfaceLanguage: rootHabloWindow.interfaceLanguage

            onCloseRequested: rootHabloWindow.closeRequested()
        }
    }

    Rectangle {
        anchors.fill: parent
        color: rootHabloWindow.st.panelColor

        HabloRail {
            id: rail

            anchors {
                left: parent.left
                top: parent.top
                bottom: parent.bottom
                leftMargin: rootHabloWindow.st.panelPadding
                topMargin: rootHabloWindow.st.sectionSpacing
                bottomMargin: rootHabloWindow.st.sectionSpacing
            }
            width: rootHabloWindow.st.railWidth
            window: rootHabloWindow
        }

        Loader {
            id: panelLoader

            // Hidden, not unloaded, under the help: the round in progress survives.
            visible: !rootHabloWindow.helpOpen
            anchors {
                left: rail.right
                right: parent.right
                top: parent.top
                bottom: speedBar.top
            }
            transform: Translate {
                id: arriveShift
            }
            focus: true
            sourceComponent: ({
                    hangman: hangmanPanel,
                    puzzle: puzzlePanel,
                    cover: coverPanel,
                    definition: definitionPanel,
                    cards: cardsPanel,
                    understand: understandPanel,
                    carnet: carnetPanel
                })[rootHabloWindow.shownTask] || puzzlePanel
            onLoaded: {
                item.forceActiveFocus();
                arrive.restart();
            }

            // A new task comes up from below its place, like the other Qreep pages.
            ParallelAnimation {
                id: arrive

                NumberAnimation {
                    target: panelLoader
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: rootHabloWindow.st.arriveDuration * 0.6
                }

                NumberAnimation {
                    target: arriveShift
                    property: "y"
                    from: 36
                    to: 0
                    duration: rootHabloWindow.st.arriveDuration
                    easing.type: Easing.OutCubic
                }
            }
        }

        // Above the speed bar, not in it: that row is already full of buttons.
        Text {
            visible: rootHabloWindow.service.lastThrown.length > 0
            anchors {
                right: parent.right
                bottom: speedBar.top
                rightMargin: rootHabloWindow.st.panelPadding
                bottomMargin: rootHabloWindow.st.accentKeySpacing
            }
            text: rootHabloWindow.service.ui(rootHabloWindow.interfaceLanguage, "thrown") + " " + rootHabloWindow.service.lastThrown
            color: rootHabloWindow.st.wrongColor
            font.pixelSize: rootHabloWindow.st.headerPixelSize
        }

        Loader {
            active: rootHabloWindow.helpOpen
            anchors.fill: panelLoader
            z: 1

            sourceComponent: HabloHelp {
                st: rootHabloWindow.st
                service: rootHabloWindow.service
                interfaceLanguage: rootHabloWindow.interfaceLanguage
                task: rootHabloWindow.task
                shownTask: rootHabloWindow.shownTask

                onCloseRequested: rootHabloWindow.helpOpen = false
            }
            onLoaded: item.forceActiveFocus()
        }

        HabloSpeedBar {
            id: speedBar

            anchors {
                left: rail.right
                right: parent.right
                bottom: parent.bottom
                leftMargin: rootHabloWindow.st.panelPadding
                rightMargin: rootHabloWindow.st.panelPadding
                bottomMargin: rootHabloWindow.st.sectionSpacing
            }
            theme: rootHabloWindow.theme
            service: rootHabloWindow.service
            card: panelLoader.item ? panelLoader.item.card : null
            fields: panelLoader.item && panelLoader.item.speechFields ? panelLoader.item.speechFields : speedBar.defaultFields
            locked: rootHabloWindow.audioLocked
            interfaceLanguage: rootHabloWindow.interfaceLanguage
        }
    }
}
