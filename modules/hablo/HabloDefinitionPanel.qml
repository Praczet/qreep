import QtQuick

// Pick the definition. 1-3 or click, Enter for the next word, F1-F4 for the
// level, hold Tab for English.
FocusScope {
    id: rootHabloDefinitionPanel

    required property QtObject theme
    required property QtObject service
    property string interfaceLanguage: "fr"
    property bool peeking: false

    signal closeRequested
    signal interfaceToggled

    readonly property QtObject st: theme.modules.hablo
    readonly property var cards: service.cards
    readonly property var card: game.card
    readonly property bool done: game.verdict !== ""
    readonly property bool hanged: game.verdict === "lost"
    readonly property color verdictColor: hanged ? st.wrongColor : st.correctColor
    readonly property var levels: ["easy", "normal", "hard", "auto"]
    readonly property string remarkLine: service.remarkLine(game, peeking)
    // Hearing the right definition before choosing would be a little too helpful.
    readonly property bool speechLocked: !game.answered

    onCardsChanged: game.start()

    Component.onCompleted: game.start()

    HabloDefinitionGame {
        id: game

        service: rootHabloDefinitionPanel.service
        maxLives: rootHabloDefinitionPanel.st.definitionLives
        setLength: rootHabloDefinitionPanel.st.definitionSetLength
    }

    Connections {
        target: rootHabloDefinitionPanel.service

        function onDefinitionLevelChanged() {
            game.roll();
        }
    }

    function t(key) {
        return service.ui(interfaceLanguage, key);
    }

    function statusText() {
        if (done && !peeking)
            return t({ exact: "setExact", won: "setWon", lost: "setLost" }[game.verdict]);

        if (!card)
            return "";

        return peeking ? card.english : card.pos;
    }

    function optionBorder(option, index) {
        if (game.answered && option.correct)
            return st.correctColor;

        return game.picked === index ? st.wrongColor : st.borderColor;
    }

    Item {
        anchors.fill: parent
        focus: true

        Keys.onPressed: event => {
            const levelIndex = [Qt.Key_F1, Qt.Key_F2, Qt.Key_F3, Qt.Key_F4].indexOf(event.key);
            const number = event.key - Qt.Key_1;

            if (event.key === Qt.Key_Escape) {
                rootHabloDefinitionPanel.closeRequested();
            } else if (levelIndex >= 0) {
                rootHabloDefinitionPanel.service.definitionLevel = rootHabloDefinitionPanel.levels[levelIndex];
            } else if (event.key === Qt.Key_Tab) {
                if (!event.isAutoRepeat) {
                    rootHabloDefinitionPanel.peeking = true;
                    if (!game.answered)
                        game.peeked = true;
                }
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                game.advance();
            } else if (number >= 0 && number <= 2 && !event.isAutoRepeat) {
                game.pick(number);
            } else {
                return;
            }
            event.accepted = true;
        }

        Keys.onReleased: event => {
            if (event.key === Qt.Key_Tab && !event.isAutoRepeat) {
                rootHabloDefinitionPanel.peeking = false;
                event.accepted = true;
            }
        }
    }

    Column {
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: rootHabloDefinitionPanel.st.panelPadding
            rightMargin: rootHabloDefinitionPanel.st.panelPadding
        }
        spacing: rootHabloDefinitionPanel.st.sectionSpacing

        Item {
            width: parent.width
            height: rootHabloDefinitionPanel.st.languageButtonHeight

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: rootHabloDefinitionPanel.service.languageName + " · " + rootHabloDefinitionPanel.t("definition")
                color: rootHabloDefinitionPanel.st.secondaryTextColor
                font.pixelSize: rootHabloDefinitionPanel.st.headerPixelSize
                font.bold: true
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: rootHabloDefinitionPanel.st.sectionSpacing

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: (game.position + 1) + " / " + game.total + " · " + rootHabloDefinitionPanel.t("lives") + " " + game.lives + " / " + game.maxLives
                    color: rootHabloDefinitionPanel.st.secondaryTextColor
                    font.pixelSize: rootHabloDefinitionPanel.st.headerPixelSize
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: rootHabloDefinitionPanel.st.languageButtonWidth
                    height: rootHabloDefinitionPanel.st.languageButtonHeight
                    radius: rootHabloDefinitionPanel.st.controlRadius
                    color: languageHover.hovered ? rootHabloDefinitionPanel.st.hoverColor : "transparent"
                    border.width: 1
                    border.color: rootHabloDefinitionPanel.st.borderColor

                    HoverHandler {
                        id: languageHover

                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: rootHabloDefinitionPanel.interfaceToggled()
                    }

                    Text {
                        anchors.centerIn: parent
                        text: rootHabloDefinitionPanel.interfaceLanguage.toUpperCase()
                        color: rootHabloDefinitionPanel.st.secondaryTextColor
                        font.pixelSize: rootHabloDefinitionPanel.st.headerPixelSize
                    }
                }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: rootHabloDefinitionPanel.st.accentKeySpacing

            Repeater {
                model: rootHabloDefinitionPanel.levels

                Rectangle {
                    id: levelButton

                    required property string modelData
                    required property int index
                    readonly property bool active: rootHabloDefinitionPanel.service.definitionLevel === modelData

                    width: rootHabloDefinitionPanel.st.levelButtonWidth
                    height: rootHabloDefinitionPanel.st.languageButtonHeight
                    radius: rootHabloDefinitionPanel.st.controlRadius
                    color: active ? rootHabloDefinitionPanel.st.levelActiveColor : levelHover.hovered ? rootHabloDefinitionPanel.st.hoverColor : "transparent"
                    border.width: 1
                    border.color: active ? rootHabloDefinitionPanel.st.accentColor : rootHabloDefinitionPanel.st.borderColor

                    HoverHandler {
                        id: levelHover

                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: rootHabloDefinitionPanel.service.definitionLevel = levelButton.modelData
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "F" + (levelButton.index + 1) + " " + rootHabloDefinitionPanel.t(levelButton.modelData)
                        color: levelButton.active ? rootHabloDefinitionPanel.st.accentColor : rootHabloDefinitionPanel.st.secondaryTextColor
                        font.pixelSize: rootHabloDefinitionPanel.st.headerPixelSize
                    }
                }
            }
        }

        Text {
            visible: !rootHabloDefinitionPanel.card
            width: parent.width
            text: rootHabloDefinitionPanel.service.loadError.length > 0 ? rootHabloDefinitionPanel.service.loadError : rootHabloDefinitionPanel.t("empty")
            color: rootHabloDefinitionPanel.st.wrongColor
            font.pixelSize: rootHabloDefinitionPanel.st.bodyPixelSize
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
        }

        Item {
            visible: !!rootHabloDefinitionPanel.card
            width: parent.width
            height: sceneHost.height

            Column {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - sceneHost.width - rootHabloDefinitionPanel.st.sectionSpacing
                spacing: rootHabloDefinitionPanel.st.sectionSpacing

                Text {
                    width: parent.width
                    text: rootHabloDefinitionPanel.card ? rootHabloDefinitionPanel.card.word : ""
                    color: rootHabloDefinitionPanel.st.primaryTextColor
                    font.pixelSize: rootHabloDefinitionPanel.st.wordPixelSize
                    font.letterSpacing: rootHabloDefinitionPanel.st.wordLetterSpacing
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: rootHabloDefinitionPanel.st.bodyPixelSize
                    horizontalAlignment: Text.AlignHCenter
                }

                Text {
                    width: parent.width
                    text: rootHabloDefinitionPanel.card && rootHabloDefinitionPanel.card.pronunciation ? rootHabloDefinitionPanel.card.pronunciation : ""
                    color: rootHabloDefinitionPanel.st.secondaryTextColor
                    font.pixelSize: rootHabloDefinitionPanel.st.pronunciationPixelSize
                    horizontalAlignment: Text.AlignHCenter
                }

                Text {
                    width: parent.width
                    text: rootHabloDefinitionPanel.statusText()
                    color: rootHabloDefinitionPanel.done && !rootHabloDefinitionPanel.peeking ? rootHabloDefinitionPanel.verdictColor : rootHabloDefinitionPanel.st.accentColor
                    font.pixelSize: rootHabloDefinitionPanel.st.metaPixelSize
                    font.bold: rootHabloDefinitionPanel.peeking || rootHabloDefinitionPanel.done
                    horizontalAlignment: Text.AlignHCenter
                }

                // Only once answered: the example sentence is a clue to the meaning.
                Text {
                    width: parent.width
                    height: Math.max(implicitHeight, rootHabloDefinitionPanel.st.bodyMinHeight)
                    text: {
                        const card = rootHabloDefinitionPanel.card;

                        if (!card || !game.answered)
                            return "";

                        return rootHabloDefinitionPanel.peeking ? card.sentenceEnglish : card.sentence;
                    }
                    color: rootHabloDefinitionPanel.st.secondaryTextColor
                    font.pixelSize: rootHabloDefinitionPanel.st.bodyPixelSize
                    font.letterSpacing: rootHabloDefinitionPanel.st.bodyLetterSpacing
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }
            }

            HabloSceneHost {
                id: sceneHost

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                st: rootHabloDefinitionPanel.st
                scene: rootHabloDefinitionPanel.service.hangmanScene
                stage: game.maxLives - game.lives
                total: game.maxLives
                lost: rootHabloDefinitionPanel.hanged
                won: game.verdict === "exact" || game.verdict === "won"
            }
        }

        Text {
            width: parent.width
            height: rootHabloDefinitionPanel.st.remarkHeight
            text: rootHabloDefinitionPanel.remarkLine
            color: rootHabloDefinitionPanel.st.nearColor
            font.pixelSize: rootHabloDefinitionPanel.st.metaPixelSize
            font.italic: true
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }

        Column {
            visible: !!rootHabloDefinitionPanel.card
            width: parent.width
            spacing: rootHabloDefinitionPanel.st.tileGap

            Repeater {
                model: game.options

                Rectangle {
                    id: option

                    required property var modelData
                    required property int index
                    readonly property bool usable: !game.answered && !rootHabloDefinitionPanel.done

                    width: parent.width
                    height: rootHabloDefinitionPanel.st.optionHeight
                    radius: rootHabloDefinitionPanel.st.controlRadius
                    color: optionHover.hovered && usable ? rootHabloDefinitionPanel.st.hoverColor : rootHabloDefinitionPanel.st.tileColor
                    border.width: game.answered && (modelData.correct || game.picked === index) ? 2 : 1
                    border.color: rootHabloDefinitionPanel.optionBorder(modelData, index)

                    HoverHandler {
                        id: optionHover

                        cursorShape: option.usable ? Qt.PointingHandCursor : Qt.ArrowCursor
                    }

                    TapHandler {
                        enabled: option.usable
                        onTapped: game.pick(option.index)
                    }

                    Text {
                        id: optionNumber

                        anchors.left: parent.left
                        anchors.leftMargin: rootHabloDefinitionPanel.st.sectionSpacing
                        anchors.verticalCenter: parent.verticalCenter
                        text: option.index + 1
                        color: rootHabloDefinitionPanel.st.secondaryTextColor
                        font.pixelSize: rootHabloDefinitionPanel.st.metaPixelSize
                    }

                    Text {
                        anchors.left: optionNumber.right
                        anchors.right: wordLabel.left
                        anchors.leftMargin: rootHabloDefinitionPanel.st.sectionSpacing
                        anchors.rightMargin: rootHabloDefinitionPanel.st.sectionSpacing
                        anchors.verticalCenter: parent.verticalCenter
                        text: rootHabloDefinitionPanel.peeking ? option.modelData.en : option.modelData.text
                        color: rootHabloDefinitionPanel.st.primaryTextColor
                        font.pixelSize: rootHabloDefinitionPanel.st.optionPixelSize
                        wrapMode: Text.WordWrap
                    }

                    // After answering, each definition admits which word it belongs to.
                    Text {
                        id: wordLabel

                        anchors.right: parent.right
                        anchors.rightMargin: rootHabloDefinitionPanel.st.sectionSpacing
                        anchors.verticalCenter: parent.verticalCenter
                        text: game.answered ? option.modelData.word : ""
                        color: option.modelData.correct ? rootHabloDefinitionPanel.st.correctColor : rootHabloDefinitionPanel.st.secondaryTextColor
                        font.pixelSize: rootHabloDefinitionPanel.st.metaPixelSize
                        font.italic: true
                    }
                }
            }
        }

        Text {
            width: parent.width
            text: rootHabloDefinitionPanel.t(rootHabloDefinitionPanel.done ? "hintDefinitionDone" : game.answered ? "hintDefinitionNext" : "hintDefinition")
            color: rootHabloDefinitionPanel.st.secondaryTextColor
            font.pixelSize: rootHabloDefinitionPanel.st.hintPixelSize
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
        }
    }
}
