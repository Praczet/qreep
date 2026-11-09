import QtQuick

// The word in pieces. Drag, click or press a number to place a piece, Enter to
// check, Backspace to take the last one back. F1-F3 pick the level.
FocusScope {
    id: rootHabloPuzzlePanel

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
    readonly property bool won: game.verdict === "exact" || game.verdict === "won"
    readonly property color verdictColor: hanged ? st.wrongColor : st.correctColor
    readonly property var levels: ["easy", "normal", "hard"]
    readonly property string remarkLine: service.remarkLine(game, peeking)

    onCardChanged: game.start(card)

    Component.onCompleted: game.start(card)

    HabloPuzzleGame {
        id: game

        service: rootHabloPuzzlePanel.service
        maxLives: rootHabloPuzzlePanel.st.puzzleLives
        remarkAfter: rootHabloPuzzlePanel.st.puzzleRemarkAfter
    }

    Connections {
        target: rootHabloPuzzlePanel.service

        function onPuzzleLevelChanged() {
            game.start(rootHabloPuzzlePanel.card);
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

    Item {
        anchors.fill: parent
        focus: true

        Keys.onPressed: event => {
            const levelIndex = [Qt.Key_F1, Qt.Key_F2, Qt.Key_F3].indexOf(event.key);
            const number = event.key === Qt.Key_0 ? 9 : event.key - Qt.Key_1;

            if (event.key === Qt.Key_Escape) {
                rootHabloPuzzlePanel.closeRequested();
            } else if (levelIndex >= 0) {
                rootHabloPuzzlePanel.service.puzzleLevel = rootHabloPuzzlePanel.levels[levelIndex];
            } else if (event.key === Qt.Key_Tab) {
                if (!event.isAutoRepeat) {
                    rootHabloPuzzlePanel.peeking = true;
                    game.peeked = true;
                }
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                if (rootHabloPuzzlePanel.done)
                    rootHabloPuzzlePanel.nextWord();
                else
                    game.check();
            } else if (event.key === Qt.Key_Backspace) {
                game.undo();
            } else if (number >= 0 && number <= 9 && !event.isAutoRepeat) {
                game.tap(number);
            } else {
                return;
            }
            event.accepted = true;
        }

        Keys.onReleased: event => {
            if (event.key === Qt.Key_Tab && !event.isAutoRepeat) {
                rootHabloPuzzlePanel.peeking = false;
                event.accepted = true;
            }
        }
    }

    Column {
        id: content

        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: rootHabloPuzzlePanel.st.panelPadding
            rightMargin: rootHabloPuzzlePanel.st.panelPadding
        }
        spacing: rootHabloPuzzlePanel.st.sectionSpacing

        Item {
            width: parent.width
            height: rootHabloPuzzlePanel.st.languageButtonHeight

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: rootHabloPuzzlePanel.service.languageName + " · " + rootHabloPuzzlePanel.t("puzzle")
                color: rootHabloPuzzlePanel.st.secondaryTextColor
                font.pixelSize: rootHabloPuzzlePanel.st.headerPixelSize
                font.bold: true
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: rootHabloPuzzlePanel.st.sectionSpacing

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: rootHabloPuzzlePanel.t("lives") + " " + game.lives + " / " + game.maxLives
                    color: rootHabloPuzzlePanel.st.secondaryTextColor
                    font.pixelSize: rootHabloPuzzlePanel.st.headerPixelSize
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: rootHabloPuzzlePanel.st.languageButtonWidth
                    height: rootHabloPuzzlePanel.st.languageButtonHeight
                    radius: rootHabloPuzzlePanel.st.controlRadius
                    color: languageHover.hovered ? rootHabloPuzzlePanel.st.hoverColor : "transparent"
                    border.width: 1
                    border.color: rootHabloPuzzlePanel.st.borderColor

                    HoverHandler {
                        id: languageHover

                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: rootHabloPuzzlePanel.interfaceToggled()
                    }

                    Text {
                        anchors.centerIn: parent
                        text: rootHabloPuzzlePanel.interfaceLanguage.toUpperCase()
                        color: rootHabloPuzzlePanel.st.secondaryTextColor
                        font.pixelSize: rootHabloPuzzlePanel.st.headerPixelSize
                    }
                }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: rootHabloPuzzlePanel.st.accentKeySpacing

            Repeater {
                model: rootHabloPuzzlePanel.levels

                Rectangle {
                    id: levelButton

                    required property string modelData
                    required property int index
                    readonly property bool active: rootHabloPuzzlePanel.service.puzzleLevel === modelData

                    width: rootHabloPuzzlePanel.st.levelButtonWidth
                    height: rootHabloPuzzlePanel.st.languageButtonHeight
                    radius: rootHabloPuzzlePanel.st.controlRadius
                    color: active ? rootHabloPuzzlePanel.st.levelActiveColor : levelHover.hovered ? rootHabloPuzzlePanel.st.hoverColor : "transparent"
                    border.width: 1
                    border.color: active ? rootHabloPuzzlePanel.st.accentColor : rootHabloPuzzlePanel.st.borderColor

                    HoverHandler {
                        id: levelHover

                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: rootHabloPuzzlePanel.service.puzzleLevel = levelButton.modelData
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "F" + (levelButton.index + 1) + " " + rootHabloPuzzlePanel.t(levelButton.modelData)
                        color: levelButton.active ? rootHabloPuzzlePanel.st.accentColor : rootHabloPuzzlePanel.st.secondaryTextColor
                        font.pixelSize: rootHabloPuzzlePanel.st.headerPixelSize
                    }
                }
            }
        }

        Text {
            visible: !rootHabloPuzzlePanel.card
            width: parent.width
            text: rootHabloPuzzlePanel.service.loadError.length > 0 ? rootHabloPuzzlePanel.service.loadError : rootHabloPuzzlePanel.t("empty")
            color: rootHabloPuzzlePanel.st.wrongColor
            font.pixelSize: rootHabloPuzzlePanel.st.bodyPixelSize
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
        }

        Item {
            visible: !!rootHabloPuzzlePanel.card
            width: parent.width
            height: Math.max(textColumn.implicitHeight, sceneHost.height)

            Column {
                id: textColumn

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - sceneHost.width - rootHabloPuzzlePanel.st.sectionSpacing
                spacing: rootHabloPuzzlePanel.st.sectionSpacing

                Text {
                    visible: !!rootHabloPuzzlePanel.card && !!rootHabloPuzzlePanel.card.pronunciation
                    width: parent.width
                    text: rootHabloPuzzlePanel.card && rootHabloPuzzlePanel.card.pronunciation ? rootHabloPuzzlePanel.card.pronunciation : ""
                    color: rootHabloPuzzlePanel.st.secondaryTextColor
                    font.pixelSize: rootHabloPuzzlePanel.st.pronunciationPixelSize
                    horizontalAlignment: Text.AlignHCenter
                }

                Text {
                    width: parent.width
                    text: {
                        const card = rootHabloPuzzlePanel.card;

                        if (!card)
                            return "";
                        if (rootHabloPuzzlePanel.peeking)
                            return card.english;

                        return rootHabloPuzzlePanel.done ? rootHabloPuzzlePanel.t(game.verdict) : card.pos;
                    }
                    color: rootHabloPuzzlePanel.done && !rootHabloPuzzlePanel.peeking ? rootHabloPuzzlePanel.verdictColor : rootHabloPuzzlePanel.st.accentColor
                    font.pixelSize: rootHabloPuzzlePanel.st.metaPixelSize
                    font.bold: rootHabloPuzzlePanel.peeking || rootHabloPuzzlePanel.done
                    horizontalAlignment: Text.AlignHCenter
                }

                Text {
                    width: parent.width
                    height: Math.max(implicitHeight, rootHabloPuzzlePanel.st.bodyMinHeight)
                    text: rootHabloPuzzlePanel.card ? (rootHabloPuzzlePanel.peeking ? rootHabloPuzzlePanel.card.englishDefinition : rootHabloPuzzlePanel.card.definition) : ""
                    color: rootHabloPuzzlePanel.st.primaryTextColor
                    font.pixelSize: rootHabloPuzzlePanel.st.bodyPixelSize
                    font.letterSpacing: rootHabloPuzzlePanel.st.bodyLetterSpacing
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }

                // Gapped until the round is over: the sentence contains the answer.
                Text {
                    width: parent.width
                    height: Math.max(implicitHeight, rootHabloPuzzlePanel.st.bodyMinHeight)
                    text: {
                        const card = rootHabloPuzzlePanel.card;

                        if (!card)
                            return "";
                        if (rootHabloPuzzlePanel.peeking)
                            return card.sentenceEnglish;

                        return rootHabloPuzzlePanel.done ? card.sentence : rootHabloPuzzlePanel.service.gapped(card.sentence, card.word);
                    }
                    color: rootHabloPuzzlePanel.st.secondaryTextColor
                    font.pixelSize: rootHabloPuzzlePanel.st.bodyPixelSize
                    font.letterSpacing: rootHabloPuzzlePanel.st.bodyLetterSpacing
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }
            }

            HabloSceneHost {
                id: sceneHost

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                st: rootHabloPuzzlePanel.st
                scene: rootHabloPuzzlePanel.service.hangmanScene
                stage: game.maxLives - game.lives
                total: game.maxLives
                lost: rootHabloPuzzlePanel.hanged
                won: rootHabloPuzzlePanel.won
            }
        }

        // Height kept empty until Mox has an opinion, so the board does not jump.
        Text {
            width: parent.width
            height: rootHabloPuzzlePanel.st.remarkHeight
            text: rootHabloPuzzlePanel.remarkLine
            color: rootHabloPuzzlePanel.st.nearColor
            font.pixelSize: rootHabloPuzzlePanel.st.metaPixelSize
            font.italic: true
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }

        // Slots on top, tray below, every position worked out from the tile index
        // so nothing has to ask the scene graph where anything ended up.
        Item {
            id: board

            // All tiles one width, so a slot's size does not give away its piece.
            readonly property int tileWidth: {
                const longest = game.tiles.reduce((size, tile) => Math.max(size, Array.from(tile.text).length), 1);

                return Math.min(width, longest * rootHabloPuzzlePanel.st.tileCharWidth + rootHabloPuzzlePanel.st.tilePadding);
            }
            readonly property int tileHeight: rootHabloPuzzlePanel.st.tileHeight
            readonly property int gap: rootHabloPuzzlePanel.st.tileGap
            readonly property int perRow: Math.max(1, Math.floor((width + gap) / (tileWidth + gap)))
            readonly property int trayTop: tileHeight + rootHabloPuzzlePanel.st.boardGap
            readonly property int trayRows: Math.max(2, Math.ceil(game.tiles.length / perRow))

            visible: !!rootHabloPuzzlePanel.card
            width: parent.width
            height: trayTop + trayRows * (tileHeight + gap) - gap

            function rowLeft(count) {
                return (width - count * (tileWidth + gap) + gap) / 2;
            }

            function slotX(slot) {
                return rowLeft(game.pieces.length) + slot * (tileWidth + gap);
            }

            function trayX(tile) {
                const row = Math.floor(tile / perRow);
                const lastRow = Math.floor((game.tiles.length - 1) / perRow);
                const count = row < lastRow ? perRow : game.tiles.length - lastRow * perRow;

                return rowLeft(count) + tile % perRow * (tileWidth + gap);
            }

            function trayY(tile) {
                return trayTop + Math.floor(tile / perRow) * (tileHeight + gap);
            }

            // Anywhere level with the slots counts as aiming at the nearest one.
            function drop(tile, centerX, centerY) {
                if (centerY > tileHeight + rootHabloPuzzlePanel.st.boardGap / 2) {
                    game.takeBack(tile);
                    return;
                }

                let best = -1;
                let bestDistance = Infinity;

                for (let slot = 0; slot < game.pieces.length; slot++) {
                    const distance = Math.abs(slotX(slot) + tileWidth / 2 - centerX);

                    if (distance < bestDistance) {
                        best = slot;
                        bestDistance = distance;
                    }
                }

                game.place(tile, best);
            }

            Repeater {
                model: game.pieces

                Rectangle {
                    required property int index

                    x: board.slotX(index)
                    width: board.tileWidth
                    height: board.tileHeight
                    radius: rootHabloPuzzlePanel.st.controlRadius
                    color: "transparent"
                    border.width: 1
                    border.color: rootHabloPuzzlePanel.st.guideColor
                    opacity: 0.5
                }
            }

            Repeater {
                model: game.tiles

                Rectangle {
                    id: tile

                    required property var modelData
                    required property int index
                    readonly property int slot: game.slotOf(index)
                    readonly property bool isLocked: slot >= 0 && game.isLocked(slot)
                    readonly property bool dragging: dragHandler.active
                    readonly property bool movable: !isLocked && !rootHabloPuzzlePanel.done
                    readonly property real homeX: slot >= 0 ? board.slotX(slot) : board.trayX(index)
                    readonly property real homeY: slot >= 0 ? 0 : board.trayY(index)
                    // Handlers drop their translation on release, so keep the last one.
                    property real heldX: 0
                    property real heldY: 0

                    x: dragging ? homeX + heldX : homeX
                    y: dragging ? homeY + heldY : homeY
                    z: dragging ? 10 : 1
                    width: board.tileWidth
                    height: board.tileHeight
                    radius: rootHabloPuzzlePanel.st.controlRadius
                    color: tileHover.hovered && movable ? rootHabloPuzzlePanel.st.hoverColor : rootHabloPuzzlePanel.st.tileColor
                    border.width: isLocked ? 2 : 1
                    border.color: isLocked ? rootHabloPuzzlePanel.st.correctColor : rootHabloPuzzlePanel.st.borderColor
                    // Lost: the fakes that were never used step back.
                    opacity: rootHabloPuzzlePanel.done && slot < 0 ? rootHabloPuzzlePanel.st.usedKeyOpacity : 1

                    Behavior on x {
                        enabled: !tile.dragging

                        NumberAnimation {
                            duration: rootHabloPuzzlePanel.st.tileSnapDuration
                            easing.type: Easing.OutCubic
                        }
                    }

                    Behavior on y {
                        enabled: !tile.dragging

                        NumberAnimation {
                            duration: rootHabloPuzzlePanel.st.tileSnapDuration
                            easing.type: Easing.OutCubic
                        }
                    }

                    HoverHandler {
                        id: tileHover

                        cursorShape: tile.movable ? Qt.PointingHandCursor : Qt.ArrowCursor
                    }

                    DragHandler {
                        id: dragHandler

                        target: null
                        enabled: tile.movable
                        onActiveTranslationChanged: {
                            if (active) {
                                tile.heldX = activeTranslation.x;
                                tile.heldY = activeTranslation.y;
                            }
                        }
                        onActiveChanged: {
                            if (active)
                                return;

                            board.drop(tile.index, tile.homeX + tile.heldX + tile.width / 2, tile.homeY + tile.heldY + tile.height / 2);
                            tile.heldX = 0;
                            tile.heldY = 0;
                        }
                    }

                    TapHandler {
                        enabled: tile.movable
                        onTapped: game.tap(tile.index)
                    }

                    Text {
                        anchors.centerIn: parent
                        text: tile.modelData.text
                        color: rootHabloPuzzlePanel.hanged && tile.slot >= 0 && !tile.isLocked ? rootHabloPuzzlePanel.st.wrongColor : tile.isLocked ? rootHabloPuzzlePanel.st.correctColor : rootHabloPuzzlePanel.st.primaryTextColor
                        font.pixelSize: rootHabloPuzzlePanel.st.tilePixelSize
                        font.letterSpacing: rootHabloPuzzlePanel.st.bodyLetterSpacing
                    }

                    Text {
                        visible: tile.index < 10 && tile.movable
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.margins: 3
                        text: (tile.index + 1) % 10
                        color: rootHabloPuzzlePanel.st.secondaryTextColor
                        font.pixelSize: rootHabloPuzzlePanel.st.tileNumberPixelSize
                    }
                }
            }
        }

        Text {
            width: parent.width
            text: rootHabloPuzzlePanel.t(rootHabloPuzzlePanel.done ? "hintPuzzleDone" : "hintPuzzle")
            color: rootHabloPuzzlePanel.st.secondaryTextColor
            font.pixelSize: rootHabloPuzzlePanel.st.hintPixelSize
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
        }
    }
}
