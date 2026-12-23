import QtQuick

// Everything in q-hablo except its frame. One of these lives as long as the game is
// open; HabloWindow and HabloPage only lend it a place, so Ctrl+Enter swaps them
// without losing the round. Ctrl+1-8 or the menu switch the task; the Ladder picks
// the game from how far the current word has climbed. Ctrl+Delete throws the card
// away, F1 shows the keys for whatever is on screen.
Item {
    id: rootHabloBody

    required property QtObject theme
    required property QtObject service
    required property string task
    property string interfaceLanguage: "fr"
    // What the Ladder tab is showing. Changes with the word, never mid-round.
    property string ladderTask: "puzzle"
    property bool helpOpen: false

    signal closeRequested
    signal modeToggleRequested
    signal interfaceToggled
    signal taskRequested(string task)

    readonly property QtObject st: theme.modules.hablo
    readonly property var tabs: ["hangman", "puzzle", "cover", "definition", "cards", "ladder", "understand", "carnet"]
    readonly property string shownTask: task === "ladder" ? ladderTask : task
    readonly property bool audioLocked: panelLoader.item ? panelLoader.item.speechLocked === true : false
    readonly property int currentRung: service.card ? service.rungOf(service.card.word) : 0

    // Ctrl+Enter already sends the text while a story is being written.
    readonly property bool writingStory: shownTask === "understand" && !!panelLoader.item && panelLoader.item.shown === "write"

    // A new frame starts with no focus of its own.
    onParentChanged: Qt.callLater(rootHabloBody.takeFocus)
    onTaskChanged: {
        helpOpen = false;
        applyLadder();
    }
    onHelpOpenChanged: {
        if (!helpOpen)
            takeFocus();
    }

    Component.onCompleted: applyLadder()

    // Later, because the panel that just asked for the next word is still in
    // the middle of its function and would rather not be deleted yet.
    Connections {
        target: rootHabloBody.service

        function onCardChanged() {
            Qt.callLater(rootHabloBody.applyLadder);
        }

        function onRungsLoaded() {
            rootHabloBody.applyLadder();
        }
    }

    function takeFocus() {
        if (!parent)
            return;

        const item = helpOpen ? helpLoader.item : panelLoader.item;

        if (item)
            item.forceActiveFocus();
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
        sequences: ["Ctrl+Return", "Ctrl+Enter"]
        context: Qt.WindowShortcut
        enabled: !rootHabloBody.writingStory
        onActivated: rootHabloBody.modeToggleRequested()
    }

    Shortcut {
        sequence: "F1"
        context: Qt.WindowShortcut
        onActivated: rootHabloBody.helpOpen = !rootHabloBody.helpOpen
    }

    Shortcut {
        sequence: "Ctrl+Space"
        context: Qt.WindowShortcut
        onActivated: rootHabloBody.sayCurrent("word")
    }

    Shortcut {
        sequence: "Ctrl+Shift+Space"
        context: Qt.WindowShortcut
        onActivated: rootHabloBody.sayCurrent("sentence")
    }

    Shortcut {
        sequence: "Ctrl+D"
        context: Qt.WindowShortcut
        onActivated: rootHabloBody.sayCurrent("definition")
    }

    Shortcut {
        sequence: "Ctrl+L"
        context: Qt.WindowShortcut
        onActivated: rootHabloBody.service.audio.toggleSlower()
    }

    // The bad card key: whatever card is on screen goes, and the game moves on.
    Shortcut {
        sequence: "Ctrl+Delete"
        context: Qt.WindowShortcut
        onActivated: {
            if (panelLoader.item && panelLoader.item.card)
                rootHabloBody.service.throwCard(panelLoader.item.card.word);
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
        model: rootHabloBody.tabs

        Item {
            id: tabShortcut

            required property string modelData
            required property int index

            Shortcut {
                sequence: "Ctrl+" + (tabShortcut.index + 1)
                context: Qt.WindowShortcut
                onActivated: rootHabloBody.taskRequested(tabShortcut.modelData)
            }
        }
    }

    Component {
        id: hangmanPanel

        HabloHangmanPanel {
            theme: rootHabloBody.theme
            service: rootHabloBody.service
            interfaceLanguage: rootHabloBody.interfaceLanguage

            onCloseRequested: rootHabloBody.closeRequested()
        }
    }

    Component {
        id: puzzlePanel

        HabloPuzzlePanel {
            theme: rootHabloBody.theme
            service: rootHabloBody.service
            interfaceLanguage: rootHabloBody.interfaceLanguage

            onCloseRequested: rootHabloBody.closeRequested()
        }
    }

    Component {
        id: coverPanel

        HabloPanel {
            theme: rootHabloBody.theme
            service: rootHabloBody.service
            interfaceLanguage: rootHabloBody.interfaceLanguage

            onCloseRequested: rootHabloBody.closeRequested()
        }
    }

    Component {
        id: definitionPanel

        HabloDefinitionPanel {
            theme: rootHabloBody.theme
            service: rootHabloBody.service
            interfaceLanguage: rootHabloBody.interfaceLanguage

            onCloseRequested: rootHabloBody.closeRequested()
        }
    }

    Component {
        id: cardsPanel

        HabloCardsPanel {
            theme: rootHabloBody.theme
            service: rootHabloBody.service
            interfaceLanguage: rootHabloBody.interfaceLanguage

            onCloseRequested: rootHabloBody.closeRequested()
        }
    }

    Component {
        id: understandPanel

        HabloUnderstandPanel {
            theme: rootHabloBody.theme
            service: rootHabloBody.service
            interfaceLanguage: rootHabloBody.interfaceLanguage

            onCloseRequested: rootHabloBody.closeRequested()
        }
    }

    Component {
        id: carnetPanel

        HabloCarnetPanel {
            theme: rootHabloBody.theme
            service: rootHabloBody.service
            interfaceLanguage: rootHabloBody.interfaceLanguage

            onCloseRequested: rootHabloBody.closeRequested()
        }
    }

    Rectangle {
        anchors.fill: parent
        color: rootHabloBody.st.mode === "page" ? "transparent" : rootHabloBody.st.panelColor

        HabloRail {
            id: rail

            anchors {
                left: parent.left
                top: parent.top
                bottom: parent.bottom
                leftMargin: rootHabloBody.st.panelPadding
                topMargin: rootHabloBody.st.sectionSpacing
                bottomMargin: rootHabloBody.st.sectionSpacing
            }
            width: rootHabloBody.st.railWidth
            body: rootHabloBody
        }

        Loader {
            id: panelLoader

            // Hidden, not unloaded, under the help: the round in progress survives.
            visible: !rootHabloBody.helpOpen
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
                })[rootHabloBody.shownTask] || puzzlePanel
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
                    duration: rootHabloBody.st.arriveDuration * 0.6
                }

                NumberAnimation {
                    target: arriveShift
                    property: "y"
                    from: 36
                    to: 0
                    duration: rootHabloBody.st.arriveDuration
                    easing.type: Easing.OutCubic
                }
            }
        }

        // Above the speed bar, not in it: that row is already full of buttons.
        Text {
            visible: rootHabloBody.service.lastThrown.length > 0
            anchors {
                right: parent.right
                bottom: speedBar.top
                rightMargin: rootHabloBody.st.panelPadding
                bottomMargin: rootHabloBody.st.accentKeySpacing
            }
            text: rootHabloBody.service.ui(rootHabloBody.interfaceLanguage, "thrown") + " " + rootHabloBody.service.lastThrown
            color: rootHabloBody.st.wrongColor
            font.pixelSize: rootHabloBody.st.headerPixelSize
        }

        Loader {
            id: helpLoader

            active: rootHabloBody.helpOpen
            anchors.fill: panelLoader
            z: 1

            sourceComponent: HabloHelp {
                st: rootHabloBody.st
                service: rootHabloBody.service
                interfaceLanguage: rootHabloBody.interfaceLanguage
                task: rootHabloBody.task
                shownTask: rootHabloBody.shownTask

                onCloseRequested: rootHabloBody.helpOpen = false
            }
            onLoaded: item.forceActiveFocus()
        }

        HabloSpeedBar {
            id: speedBar

            anchors {
                left: rail.right
                right: parent.right
                bottom: parent.bottom
                leftMargin: rootHabloBody.st.panelPadding
                rightMargin: rootHabloBody.st.panelPadding
                bottomMargin: rootHabloBody.st.sectionSpacing
            }
            theme: rootHabloBody.theme
            service: rootHabloBody.service
            card: panelLoader.item ? panelLoader.item.card : null
            fields: panelLoader.item && panelLoader.item.speechFields ? panelLoader.item.speechFields : speedBar.defaultFields
            locked: rootHabloBody.audioLocked
            interfaceLanguage: rootHabloBody.interfaceLanguage
        }
    }
}
