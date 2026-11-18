import QtQuick
import Quickshell

// One normal Hyprland window for every task, so changing game does not forget
// where you put it. Ctrl+1-8 or the tabs switch; the Ladder tab picks the game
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
    // The game tabs fold to the one in play, like the speed chip: hover or click
    // it to see them all. With the Carnet open, the last game stays as the way back.
    property string lastGame: task !== "carnet" ? task : "hangman"
    readonly property string gameTab: task !== "carnet" ? task : lastGame
    property bool tabsPinned: false
    property bool tabsHovered: false
    readonly property bool tabsOpen: tabsPinned || tabsHovered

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
        tabsPinned = false;
        if (task !== "carnet")
            lastGame = task;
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

        // Name, slogan, days in a row and the interface language. The panels
        // keep their own header for the task; this one is the game's.
        Item {
            id: brand

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                leftMargin: rootHabloWindow.st.panelPadding
                rightMargin: rootHabloWindow.st.panelPadding
                topMargin: rootHabloWindow.st.sectionSpacing
            }
            height: rootHabloWindow.st.brandBadgeSize

            // The Qreep icon set's Hablo icon, in the theme's colours when Unclaimed
            // Bloom has recoloured it (docs/orbit-icons.md), the plain one otherwise.
            Image {
                id: brandBadge

                property bool themedFailed: false

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: rootHabloWindow.st.brandBadgeSize
                height: rootHabloWindow.st.brandBadgeSize
                sourceSize.width: width * 2
                sourceSize.height: height * 2
                fillMode: Image.PreserveAspectFit
                smooth: true
                // Off, or a new theme would keep showing the old colours.
                cache: false
                source: themedFailed ? rootHabloWindow.st.iconPlain : rootHabloWindow.st.iconThemed

                onStatusChanged: {
                    if (status === Image.Error && !themedFailed)
                        themedFailed = true;
                }
            }

            Column {
                anchors.left: brandBadge.right
                anchors.leftMargin: rootHabloWindow.st.sectionSpacing * 0.75
                anchors.verticalCenter: parent.verticalCenter

                Text {
                    text: "Q-Hablo"
                    color: rootHabloWindow.st.primaryTextColor
                    font.pixelSize: rootHabloWindow.st.brandTitlePixelSize
                    font.bold: true
                }

                Text {
                    text: rootHabloWindow.service.ui(rootHabloWindow.interfaceLanguage, "slogan")
                    color: rootHabloWindow.st.secondaryTextColor
                    font.pixelSize: rootHabloWindow.st.brandSloganPixelSize
                }
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: rootHabloWindow.st.sectionSpacing

                // The way into F1 for anyone who has not met F1 yet.
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: rootHabloWindow.st.languageBadgeSize
                    height: rootHabloWindow.st.languageBadgeSize
                    radius: width / 2
                    color: rootHabloWindow.helpOpen ? rootHabloWindow.st.levelActiveColor : helpHover.hovered ? rootHabloWindow.st.hoverColor : "transparent"
                    border.width: 1
                    border.color: rootHabloWindow.helpOpen ? rootHabloWindow.st.accentColor : rootHabloWindow.st.borderColor

                    HoverHandler {
                        id: helpHover

                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: rootHabloWindow.helpOpen = !rootHabloWindow.helpOpen
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "?"
                        color: rootHabloWindow.helpOpen ? rootHabloWindow.st.accentColor : rootHabloWindow.st.secondaryTextColor
                        font.pixelSize: rootHabloWindow.st.headerPixelSize
                        font.bold: true
                    }
                }

                // Days in a row, straight from the log. Zero is shown too: it is true.
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "🔥 " + rootHabloWindow.service.streak
                    color: rootHabloWindow.service.streak > 0 ? rootHabloWindow.st.primaryTextColor : rootHabloWindow.st.secondaryTextColor
                    font.pixelSize: rootHabloWindow.st.brandStreakPixelSize
                }

                // The interface language, FR or EN. Click to switch; the task
                // headers already say which language is being learned.
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: rootHabloWindow.st.languageBadgeSize
                    height: rootHabloWindow.st.languageBadgeSize
                    radius: width / 2
                    color: languageHover.hovered ? rootHabloWindow.st.hoverColor : rootHabloWindow.st.tileColor

                    HoverHandler {
                        id: languageHover

                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: rootHabloWindow.interfaceToggled()
                    }

                    Text {
                        anchors.centerIn: parent
                        text: rootHabloWindow.interfaceLanguage.toUpperCase()
                        color: rootHabloWindow.st.secondaryTextColor
                        font.pixelSize: rootHabloWindow.st.headerPixelSize
                        font.bold: true
                    }
                }
            }
        }

        Item {
            id: tabBar

            anchors {
                left: parent.left
                right: parent.right
                top: brand.bottom
                leftMargin: rootHabloWindow.st.panelPadding
                rightMargin: rootHabloWindow.st.panelPadding
                topMargin: rootHabloWindow.st.sectionSpacing
            }
            height: rootHabloWindow.st.tabHeight

            // The games. The Carnet is not one, so it stands apart on the right.
            Row {
                id: gameTabs

                anchors.left: parent.left
                spacing: rootHabloWindow.st.tabSpacing

                HoverHandler {
                    onHoveredChanged: {
                        if (hovered) {
                            tabsClose.stop();
                            rootHabloWindow.tabsHovered = true;
                        } else {
                            tabsClose.restart();
                        }
                    }
                }

                Repeater {
                    model: rootHabloWindow.tabs.filter(tab => tab !== "carnet")

                    HabloTab {
                        window: rootHabloWindow
                        folded: !rootHabloWindow.tabsOpen && modelData !== rootHabloWindow.gameTab
                    }
                }

                // Says there is more to unfold, and unfolds it on a click.
                Text {
                    visible: !rootHabloWindow.tabsOpen
                    anchors.verticalCenter: parent.verticalCenter
                    leftPadding: rootHabloWindow.st.accentKeySpacing
                    text: "›"
                    color: rootHabloWindow.st.secondaryTextColor
                    font.pixelSize: rootHabloWindow.st.brandTitlePixelSize

                    TapHandler {
                        onTapped: rootHabloWindow.tabsPinned = true
                    }
                }
            }

            // A short grace period, so moving to a tab does not fold them away.
            Timer {
                id: tabsClose

                interval: rootHabloWindow.st.speedFoldCloseDelay
                onTriggered: rootHabloWindow.tabsHovered = false
            }

            HabloTab {
                id: carnetTab

                window: rootHabloWindow

                anchors.right: parent.right
                modelData: "carnet"
                // Makes room while the games are unfolded; eight tabs do not fit in one row.
                folded: rootHabloWindow.tabsOpen
            }
        }

        Rectangle {
            id: separator

            anchors {
                left: parent.left
                right: parent.right
                top: tabBar.bottom
                leftMargin: rootHabloWindow.st.panelPadding
                rightMargin: rootHabloWindow.st.panelPadding
                topMargin: rootHabloWindow.st.sectionSpacing
            }
            height: 1
            color: rootHabloWindow.st.borderColor
            opacity: rootHabloWindow.st.separatorOpacity
        }

        Loader {
            id: panelLoader

            // Hidden, not unloaded, under the help: the round in progress survives.
            visible: !rootHabloWindow.helpOpen
            anchors {
                left: parent.left
                right: parent.right
                top: separator.bottom
                bottom: speedBar.top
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
            onLoaded: item.forceActiveFocus()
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
                left: parent.left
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
