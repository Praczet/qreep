import QtQuick

// Hangman: type or click a letter, every copy of it appears, every miss advances
// the scene. F1-F4 pick the level, hold Tab for English, Enter for next word.
FocusScope {
    id: rootHabloHangmanPanel

    required property QtObject theme
    required property QtObject service
    property string interfaceLanguage: "fr"
    property bool peeking: false

    signal closeRequested
    signal interfaceToggled

    readonly property QtObject st: theme.modules.hablo
    readonly property var card: service.card
    readonly property bool done: game.verdict !== ""
    readonly property bool hanged: game.verdict === "lost"
    readonly property int stage: game.maxLives - game.lives
    readonly property color verdictColor: hanged ? st.wrongColor : st.correctColor
    readonly property var levels: ["easy", "normal", "hard", "extreme"]
    readonly property string remarkLine: service.remarkLine(game, peeking)

    onCardChanged: game.start(card)

    Component.onCompleted: game.start(card)

    HabloHangmanGame {
        id: game

        service: rootHabloHangmanPanel.service
        maxLives: rootHabloHangmanPanel.st.hangmanLives
        remarkAfter: rootHabloHangmanPanel.st.remarkAfterMisses
    }

    Connections {
        target: rootHabloHangmanPanel.service

        function onHangmanLevelChanged() {
            game.start(rootHabloHangmanPanel.card);
        }
    }

    function t(key) {
        return service.ui(interfaceLanguage, key);
    }

    function nextWord() {
        const before = card;

        service.next();
        if (card === before)
            game.start(card);
    }

    function letterColor(state) {
        if (state === "accent")
            return st.nearColor;

        return state === "missing" ? st.wrongColor : st.primaryTextColor;
    }

    Item {
        anchors.fill: parent
        focus: true

        Keys.onPressed: event => {
            const levelIndex = [Qt.Key_F1, Qt.Key_F2, Qt.Key_F3, Qt.Key_F4].indexOf(event.key);

            if (event.key === Qt.Key_Escape) {
                rootHabloHangmanPanel.closeRequested();
            } else if (levelIndex >= 0) {
                rootHabloHangmanPanel.service.hangmanLevel = rootHabloHangmanPanel.levels[levelIndex];
            } else if (event.key === Qt.Key_Tab) {
                if (!event.isAutoRepeat) {
                    rootHabloHangmanPanel.peeking = true;
                    game.peeked = true;
                }
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                if (rootHabloHangmanPanel.done)
                    rootHabloHangmanPanel.nextWord();
            } else if (event.text.length > 0 && !event.isAutoRepeat) {
                game.press(event.text);
            } else {
                return;
            }
            event.accepted = true;
        }

        Keys.onReleased: event => {
            if (event.key === Qt.Key_Tab && !event.isAutoRepeat) {
                rootHabloHangmanPanel.peeking = false;
                event.accepted = true;
            }
        }
    }

    Item {
        id: panel

        anchors.fill: parent

        Column {
            id: content

            anchors {
                left: parent.left
                right: parent.right
                verticalCenter: parent.verticalCenter
                leftMargin: rootHabloHangmanPanel.st.panelPadding
                rightMargin: rootHabloHangmanPanel.st.panelPadding
            }
            spacing: rootHabloHangmanPanel.st.sectionSpacing

            Item {
                width: parent.width
                height: rootHabloHangmanPanel.st.languageButtonHeight

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: rootHabloHangmanPanel.service.languageName + " · " + rootHabloHangmanPanel.t("hangman")
                    color: rootHabloHangmanPanel.st.secondaryTextColor
                    font.pixelSize: rootHabloHangmanPanel.st.headerPixelSize
                    font.bold: true
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: rootHabloHangmanPanel.st.sectionSpacing

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: rootHabloHangmanPanel.t("lives") + " " + game.lives + " / " + game.maxLives
                        color: rootHabloHangmanPanel.st.secondaryTextColor
                        font.pixelSize: rootHabloHangmanPanel.st.headerPixelSize
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: rootHabloHangmanPanel.st.languageButtonWidth
                        height: rootHabloHangmanPanel.st.languageButtonHeight
                        radius: rootHabloHangmanPanel.st.controlRadius
                        color: languageHover.hovered ? rootHabloHangmanPanel.st.hoverColor : "transparent"
                        border.width: 1
                        border.color: rootHabloHangmanPanel.st.borderColor

                        HoverHandler {
                            id: languageHover

                            cursorShape: Qt.PointingHandCursor
                        }

                        TapHandler {
                            onTapped: rootHabloHangmanPanel.interfaceToggled()
                        }

                        Text {
                            anchors.centerIn: parent
                            text: rootHabloHangmanPanel.interfaceLanguage.toUpperCase()
                            color: rootHabloHangmanPanel.st.secondaryTextColor
                            font.pixelSize: rootHabloHangmanPanel.st.headerPixelSize
                        }
                    }
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: rootHabloHangmanPanel.st.accentKeySpacing

                Repeater {
                    model: rootHabloHangmanPanel.levels

                    Rectangle {
                        id: levelButton

                        required property string modelData
                        required property int index
                        readonly property bool active: rootHabloHangmanPanel.service.hangmanLevel === modelData

                        width: rootHabloHangmanPanel.st.levelButtonWidth
                        height: rootHabloHangmanPanel.st.languageButtonHeight
                        radius: rootHabloHangmanPanel.st.controlRadius
                        color: active ? rootHabloHangmanPanel.st.levelActiveColor : levelHover.hovered ? rootHabloHangmanPanel.st.hoverColor : "transparent"
                        border.width: 1
                        border.color: active ? rootHabloHangmanPanel.st.accentColor : rootHabloHangmanPanel.st.borderColor

                        HoverHandler {
                            id: levelHover

                            cursorShape: Qt.PointingHandCursor
                        }

                        TapHandler {
                            onTapped: rootHabloHangmanPanel.service.hangmanLevel = levelButton.modelData
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "F" + (levelButton.index + 1) + " " + rootHabloHangmanPanel.t(levelButton.modelData)
                            color: levelButton.active ? rootHabloHangmanPanel.st.accentColor : rootHabloHangmanPanel.st.secondaryTextColor
                            font.pixelSize: rootHabloHangmanPanel.st.headerPixelSize
                        }
                    }
                }
            }

            Text {
                visible: !rootHabloHangmanPanel.card
                width: parent.width
                text: rootHabloHangmanPanel.service.loadError.length > 0 ? rootHabloHangmanPanel.service.loadError : rootHabloHangmanPanel.t("empty")
                color: rootHabloHangmanPanel.st.wrongColor
                font.pixelSize: rootHabloHangmanPanel.st.bodyPixelSize
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }

            Item {
                id: wordSlot

                visible: !!rootHabloHangmanPanel.card
                width: parent.width
                height: Math.max(textColumn.implicitHeight, rootHabloHangmanPanel.st.sceneHeight * rootHabloHangmanPanel.st.sceneScale)

                Column {
                    id: textColumn

                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - rootHabloHangmanPanel.st.sceneWidth * rootHabloHangmanPanel.st.sceneScale - rootHabloHangmanPanel.st.sectionSpacing
                    spacing: rootHabloHangmanPanel.st.sectionSpacing

                    Item {
                        id: wordArea

                        readonly property real cellWidth: Math.min(rootHabloHangmanPanel.st.letterCellWidth, width / Math.max(1, game.letters.length) - rootHabloHangmanPanel.st.letterCellSpacing)

                        width: parent.width
                        height: rootHabloHangmanPanel.st.letterCellHeight

                        Row {
                            anchors.centerIn: parent
                            spacing: rootHabloHangmanPanel.st.letterCellSpacing

                            Repeater {
                                model: game.letters

                                Item {
                                    id: letterCell

                                    required property string modelData
                                    required property int index
                                    readonly property string cellState: game.states[index] || ""
                                    // Only the easy level draws handwriting lines.
                                    readonly property string shape: game.rule.shapes && cellState !== "fixed" ? rootHabloHangmanPanel.service.letterShape(modelData) : ""

                                    width: wordArea.cellWidth
                                    height: rootHabloHangmanPanel.st.letterCellHeight

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        anchors.baseline: parent.top
                                        anchors.baselineOffset: rootHabloHangmanPanel.st.guideBaseline
                                        text: letterCell.cellState !== "" ? letterCell.modelData : ""
                                        color: rootHabloHangmanPanel.letterColor(letterCell.cellState)
                                        font.pixelSize: rootHabloHangmanPanel.st.wordPixelSize
                                    }

                                    // One rule per guide, each drawn only when this letter needs it.
                                    Repeater {
                                        model: [
                                            { y: rootHabloHangmanPanel.st.guideAscender, shown: letterCell.shape === "tall" },
                                            { y: rootHabloHangmanPanel.st.guideXHeight, shown: letterCell.shape !== "" },
                                            { y: rootHabloHangmanPanel.st.guideBaseline, shown: letterCell.shape !== "" },
                                            { y: rootHabloHangmanPanel.st.guideDescender, shown: letterCell.shape === "long" },
                                            { y: rootHabloHangmanPanel.st.underlineY, shown: letterCell.shape === "" && letterCell.cellState !== "fixed" }
                                        ]

                                        Rectangle {
                                            required property var modelData

                                            visible: modelData.shown
                                            y: modelData.y
                                            width: letterCell.width
                                            height: rootHabloHangmanPanel.st.guideLineHeight
                                            color: rootHabloHangmanPanel.st.guideColor
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        visible: !!rootHabloHangmanPanel.card && !!rootHabloHangmanPanel.card.pronunciation
                        width: parent.width
                        text: rootHabloHangmanPanel.card && rootHabloHangmanPanel.card.pronunciation ? rootHabloHangmanPanel.card.pronunciation : ""
                        color: rootHabloHangmanPanel.st.secondaryTextColor
                        font.pixelSize: rootHabloHangmanPanel.st.pronunciationPixelSize
                        horizontalAlignment: Text.AlignHCenter
                    }

                    Text {
                        visible: !!rootHabloHangmanPanel.card
                        width: parent.width
                        text: {
                            const card = rootHabloHangmanPanel.card;

                            if (!card)
                                return "";
                            if (rootHabloHangmanPanel.peeking)
                                return card.english;

                            return rootHabloHangmanPanel.done ? rootHabloHangmanPanel.t(game.verdict) : card.pos;
                        }
                        color: rootHabloHangmanPanel.done && !rootHabloHangmanPanel.peeking ? rootHabloHangmanPanel.verdictColor : rootHabloHangmanPanel.st.accentColor
                        font.pixelSize: rootHabloHangmanPanel.st.metaPixelSize
                        font.bold: rootHabloHangmanPanel.peeking || rootHabloHangmanPanel.done
                        horizontalAlignment: Text.AlignHCenter
                    }

                    Text {
                        visible: !!rootHabloHangmanPanel.card
                        width: parent.width
                        height: Math.max(implicitHeight, rootHabloHangmanPanel.st.bodyMinHeight)
                        text: rootHabloHangmanPanel.card ? (rootHabloHangmanPanel.peeking ? rootHabloHangmanPanel.card.englishDefinition : rootHabloHangmanPanel.card.definition) : ""
                        color: rootHabloHangmanPanel.st.primaryTextColor
                        font.pixelSize: rootHabloHangmanPanel.st.bodyPixelSize
                        font.letterSpacing: rootHabloHangmanPanel.st.bodyLetterSpacing
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }

                    // Gapped until the round is over: the sentence contains the answer.
                    Text {
                        visible: !!rootHabloHangmanPanel.card
                        width: parent.width
                        height: Math.max(implicitHeight, rootHabloHangmanPanel.st.bodyMinHeight)
                        text: {
                            const card = rootHabloHangmanPanel.card;

                            if (!card)
                                return "";
                            if (rootHabloHangmanPanel.peeking)
                                return card.sentenceEnglish;

                            return rootHabloHangmanPanel.done ? card.sentence : rootHabloHangmanPanel.service.gapped(card.sentence, card.word);
                        }
                        color: rootHabloHangmanPanel.st.secondaryTextColor
                        font.pixelSize: rootHabloHangmanPanel.st.bodyPixelSize
                        font.letterSpacing: rootHabloHangmanPanel.st.bodyLetterSpacing
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }
                }

                HabloSceneHost {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    st: rootHabloHangmanPanel.st
                    scene: rootHabloHangmanPanel.service.hangmanScene
                    stage: rootHabloHangmanPanel.stage
                    total: game.maxLives
                    lost: rootHabloHangmanPanel.hanged
                    won: game.verdict === "exact" || game.verdict === "won"
                }
            }

            // Height kept empty until Mox has an opinion, so the card does not jump.
            Text {
                width: parent.width
                height: rootHabloHangmanPanel.st.remarkHeight
                text: rootHabloHangmanPanel.remarkLine
                color: rootHabloHangmanPanel.st.nearColor
                font.pixelSize: rootHabloHangmanPanel.st.metaPixelSize
                font.italic: true
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }

            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: rootHabloHangmanPanel.st.accentKeySpacing

                Repeater {
                    model: rootHabloHangmanPanel.service.keyboardRows

                    Row {
                        id: keyRow

                        required property var modelData

                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: rootHabloHangmanPanel.st.accentKeySpacing

                        Repeater {
                            model: keyRow.modelData

                            Rectangle {
                                id: letterKey

                                required property string modelData
                                // Hard and extreme do not admit to what you already tried.
                                readonly property bool crossedOut: game.rule.markWrong && game.isUsed(modelData)
                                readonly property bool usable: !crossedOut && !rootHabloHangmanPanel.done

                                width: rootHabloHangmanPanel.st.accentKeySize
                                height: rootHabloHangmanPanel.st.accentKeySize
                                radius: rootHabloHangmanPanel.st.controlRadius
                                color: keyHover.hovered && usable ? rootHabloHangmanPanel.st.hoverColor : "transparent"
                                border.width: 1
                                border.color: rootHabloHangmanPanel.st.borderColor
                                opacity: usable ? 1 : rootHabloHangmanPanel.st.usedKeyOpacity

                                HoverHandler {
                                    id: keyHover

                                    cursorShape: letterKey.usable ? Qt.PointingHandCursor : Qt.ArrowCursor
                                }

                                TapHandler {
                                    enabled: letterKey.usable
                                    onTapped: game.press(letterKey.modelData)
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: letterKey.modelData
                                    color: rootHabloHangmanPanel.st.primaryTextColor
                                    font.pixelSize: rootHabloHangmanPanel.st.accentKeyPixelSize
                                }
                            }
                        }
                    }
                }
            }

            Text {
                width: parent.width
                text: rootHabloHangmanPanel.t(rootHabloHangmanPanel.done ? "hintHangmanDone" : "hintHangman")
                color: rootHabloHangmanPanel.st.secondaryTextColor
                font.pixelSize: rootHabloHangmanPanel.st.hintPixelSize
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }
        }
    }
}
