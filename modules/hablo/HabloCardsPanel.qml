import QtQuick

// Flashcards. Enter turns the card, then 1-3 or click says how it went. Hold Tab
// for English.
FocusScope {
    id: rootHabloCardsPanel

    required property QtObject theme
    required property QtObject service
    property string interfaceLanguage: "fr"
    property bool peeking: false

    signal closeRequested
    signal interfaceToggled

    readonly property QtObject st: theme.modules.hablo
    readonly property var cards: service.cards
    readonly property var card: game.card
    // The sentence and definition are the back of the card.
    readonly property bool speechLocked: !game.revealed
    readonly property var ratings: [
        { verdict: "known", label: "known", color: st.correctColor },
        { verdict: "notyet", label: "notYet", color: st.nearColor },
        { verdict: "never", label: "never", color: st.wrongColor }
    ]

    onCardsChanged: game.start(false)

    Component.onCompleted: game.start(false)

    // History arrives from sqlite after the panel can already exist.
    Connections {
        target: rootHabloCardsPanel.service

        function onRungsLoaded() {
            game.start(false);
        }
    }

    HabloCardsGame {
        id: game

        service: rootHabloCardsPanel.service
        returnAfter: rootHabloCardsPanel.st.cardsReturnAfter
    }

    function t(key) {
        return service.ui(interfaceLanguage, key);
    }

    Item {
        anchors.fill: parent
        focus: true

        Keys.onPressed: event => {
            const number = event.key - Qt.Key_1;

            if (event.key === Qt.Key_Escape) {
                rootHabloCardsPanel.closeRequested();
            } else if (event.key === Qt.Key_Tab) {
                if (!event.isAutoRepeat)
                    rootHabloCardsPanel.peeking = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                if (rootHabloCardsPanel.card)
                    game.reveal();
                else
                    game.start(true);
            } else if (number >= 0 && number <= 2 && !event.isAutoRepeat) {
                game.rate(rootHabloCardsPanel.ratings[number].verdict);
            } else {
                return;
            }
            event.accepted = true;
        }

        Keys.onReleased: event => {
            if (event.key === Qt.Key_Tab && !event.isAutoRepeat) {
                rootHabloCardsPanel.peeking = false;
                event.accepted = true;
            }
        }
    }

    Column {
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: rootHabloCardsPanel.st.panelPadding
            rightMargin: rootHabloCardsPanel.st.panelPadding
        }
        spacing: rootHabloCardsPanel.st.sectionSpacing

        Item {
            width: parent.width
            height: rootHabloCardsPanel.st.languageButtonHeight

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: rootHabloCardsPanel.service.languageName + " · " + rootHabloCardsPanel.t("cards")
                color: rootHabloCardsPanel.st.secondaryTextColor
                font.pixelSize: rootHabloCardsPanel.st.headerPixelSize
                font.bold: true
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: rootHabloCardsPanel.st.sectionSpacing

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: rootHabloCardsPanel.t("cardsLeft") + " " + game.queue.length
                    color: rootHabloCardsPanel.st.secondaryTextColor
                    font.pixelSize: rootHabloCardsPanel.st.headerPixelSize
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: rootHabloCardsPanel.st.languageButtonWidth
                    height: rootHabloCardsPanel.st.languageButtonHeight
                    radius: rootHabloCardsPanel.st.controlRadius
                    color: languageHover.hovered ? rootHabloCardsPanel.st.hoverColor : "transparent"
                    border.width: 1
                    border.color: rootHabloCardsPanel.st.borderColor

                    HoverHandler {
                        id: languageHover

                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: rootHabloCardsPanel.interfaceToggled()
                    }

                    Text {
                        anchors.centerIn: parent
                        text: rootHabloCardsPanel.interfaceLanguage.toUpperCase()
                        color: rootHabloCardsPanel.st.secondaryTextColor
                        font.pixelSize: rootHabloCardsPanel.st.headerPixelSize
                    }
                }
            }
        }

        Text {
            visible: !rootHabloCardsPanel.card
            width: parent.width
            height: rootHabloCardsPanel.st.answerSlotHeight
            text: rootHabloCardsPanel.t("cardsNone")
            color: rootHabloCardsPanel.st.secondaryTextColor
            font.pixelSize: rootHabloCardsPanel.st.bodyPixelSize
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.WordWrap
        }

        Text {
            visible: !!rootHabloCardsPanel.card
            width: parent.width
            height: rootHabloCardsPanel.st.answerSlotHeight
            text: rootHabloCardsPanel.card ? rootHabloCardsPanel.card.word : ""
            color: rootHabloCardsPanel.st.primaryTextColor
            font.pixelSize: rootHabloCardsPanel.st.wordPixelSize
            font.letterSpacing: rootHabloCardsPanel.st.wordLetterSpacing
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }

        Text {
            visible: !!rootHabloCardsPanel.card
            width: parent.width
            text: rootHabloCardsPanel.card && rootHabloCardsPanel.card.pronunciation ? rootHabloCardsPanel.card.pronunciation : ""
            color: rootHabloCardsPanel.st.secondaryTextColor
            font.pixelSize: rootHabloCardsPanel.st.pronunciationPixelSize
            horizontalAlignment: Text.AlignHCenter
        }

        // The back of the card. Held open so turning it does not move the word.
        Column {
            visible: !!rootHabloCardsPanel.card
            width: parent.width
            height: rootHabloCardsPanel.st.cardBackHeight
            spacing: rootHabloCardsPanel.st.sectionSpacing
            opacity: game.revealed ? 1 : 0

            Text {
                width: parent.width
                text: rootHabloCardsPanel.card ? (rootHabloCardsPanel.peeking ? rootHabloCardsPanel.card.english : rootHabloCardsPanel.card.pos) : ""
                color: rootHabloCardsPanel.st.accentColor
                font.pixelSize: rootHabloCardsPanel.st.metaPixelSize
                horizontalAlignment: Text.AlignHCenter
            }

            Text {
                width: parent.width
                text: rootHabloCardsPanel.card ? (rootHabloCardsPanel.peeking ? rootHabloCardsPanel.card.englishDefinition : rootHabloCardsPanel.card.definition) : ""
                color: rootHabloCardsPanel.st.primaryTextColor
                font.pixelSize: rootHabloCardsPanel.st.bodyPixelSize
                font.letterSpacing: rootHabloCardsPanel.st.bodyLetterSpacing
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }

            Text {
                width: parent.width
                text: rootHabloCardsPanel.card ? (rootHabloCardsPanel.peeking ? rootHabloCardsPanel.card.sentenceEnglish : rootHabloCardsPanel.card.sentence) : ""
                color: rootHabloCardsPanel.st.secondaryTextColor
                font.pixelSize: rootHabloCardsPanel.st.bodyPixelSize
                font.letterSpacing: rootHabloCardsPanel.st.bodyLetterSpacing
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: rootHabloCardsPanel.st.tileGap
            opacity: game.revealed ? 1 : 0

            Repeater {
                model: rootHabloCardsPanel.ratings

                Rectangle {
                    id: ratingButton

                    required property var modelData
                    required property int index

                    width: rootHabloCardsPanel.st.ratingWidth
                    height: rootHabloCardsPanel.st.tileHeight
                    radius: rootHabloCardsPanel.st.controlRadius
                    color: ratingHover.hovered && game.revealed ? rootHabloCardsPanel.st.hoverColor : rootHabloCardsPanel.st.tileColor
                    border.width: 1
                    border.color: modelData.color

                    HoverHandler {
                        id: ratingHover

                        cursorShape: game.revealed ? Qt.PointingHandCursor : Qt.ArrowCursor
                    }

                    TapHandler {
                        enabled: game.revealed
                        onTapped: game.rate(ratingButton.modelData.verdict)
                    }

                    Text {
                        anchors.centerIn: parent
                        text: (ratingButton.index + 1) + "  " + rootHabloCardsPanel.t(ratingButton.modelData.label)
                        color: ratingButton.modelData.color
                        font.pixelSize: rootHabloCardsPanel.st.optionPixelSize
                    }
                }
            }
        }

        Text {
            width: parent.width
            text: rootHabloCardsPanel.t(!rootHabloCardsPanel.card ? "hintCardsNone" : game.revealed ? "hintCardsRate" : "hintCards")
            color: rootHabloCardsPanel.st.secondaryTextColor
            font.pixelSize: rootHabloCardsPanel.st.hintPixelSize
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
        }
    }
}
