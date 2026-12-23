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

    onCardsChanged: game.sync()

    Component.onCompleted: game.start(false)

    // History arrives from sqlite after the panel can already exist.
    Connections {
        target: rootHabloCardsPanel.service

        function onRungsLoaded() {
            game.start(false);
        }
    }

    // The word waits in the middle of the card and rises to make room for the back.
    Translate {
        id: faceShift

        y: game.revealed ? 0 : rootHabloCardsPanel.st.cardBackHeight / 2

        Behavior on y {
            enabled: game.revealed

            NumberAnimation {
                duration: rootHabloCardsPanel.st.arriveDuration
                easing.type: Easing.OutCubic
            }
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
            top: parent.top
            topMargin: rootHabloCardsPanel.st.sectionSpacing
            leftMargin: rootHabloCardsPanel.st.panelPadding
            rightMargin: rootHabloCardsPanel.st.panelPadding
        }
        spacing: rootHabloCardsPanel.st.sectionSpacing

        HabloHeader {
            width: parent.width
            theme: rootHabloCardsPanel.theme
            title: rootHabloCardsPanel.t("cards")
            status: rootHabloCardsPanel.t("cardsLeft") + " " + game.queue.length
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

        HabloCard {
            visible: !!rootHabloCardsPanel.card
            width: parent.width
            st: rootHabloCardsPanel.st

            Text {
                visible: !!rootHabloCardsPanel.card
                width: parent.width
                height: rootHabloCardsPanel.st.answerSlotHeight
                text: rootHabloCardsPanel.card ? rootHabloCardsPanel.card.word : ""
                color: rootHabloCardsPanel.st.primaryTextColor
                font.pixelSize: rootHabloCardsPanel.st.heroPixelSize
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: rootHabloCardsPanel.st.bodyPixelSize
                font.letterSpacing: rootHabloCardsPanel.st.wordLetterSpacing
                transform: faceShift
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }

            Text {
                visible: !!rootHabloCardsPanel.card
                width: parent.width
                text: rootHabloCardsPanel.card && rootHabloCardsPanel.card.pronunciation ? rootHabloCardsPanel.card.pronunciation : ""
                color: rootHabloCardsPanel.st.secondaryTextColor
                font.pixelSize: rootHabloCardsPanel.st.pronunciationPixelSize
                transform: faceShift
                horizontalAlignment: Text.AlignHCenter
            }

            // The back of the card. Held open so turning it does not move the word.
            Column {
                visible: !!rootHabloCardsPanel.card
                width: parent.width
                height: rootHabloCardsPanel.st.cardBackHeight
                spacing: rootHabloCardsPanel.st.sectionSpacing
                opacity: game.revealed ? 1 : 0

                Behavior on opacity {
                    enabled: game.revealed

                    NumberAnimation {
                        duration: rootHabloCardsPanel.st.arriveDuration
                    }
                }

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
            color: rootHabloCardsPanel.st.faintTextColor
            font.pixelSize: rootHabloCardsPanel.st.hintPixelSize
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
        }
    }
}
