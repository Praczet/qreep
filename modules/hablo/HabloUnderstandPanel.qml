import QtQuick

// Understanding: read a short story, then write what you understood. Levels, per
// story: 0 story and English in view, answer in either language; 1 story in view,
// answer in French; 2 from memory, in French. Auto climbs at 75 %. Mistral scores it against the story's key points and, for French,
// points out the mistakes. Scoring lives in the service, so you can go and do
// flashcards while it runs and come back to the result.
FocusScope {
    id: rootHabloUnderstandPanel

    required property QtObject theme
    required property QtObject service
    property string interfaceLanguage: "fr"
    property bool peeking: false
    // read | write. Waiting and result come from the service.
    property string phase: "read"

    signal closeRequested

    readonly property QtObject st: theme.modules.hablo
    readonly property var story: service.story
    readonly property bool mine: !!story && service.scoreStoryId === story.id
    readonly property bool waiting: mine && (service.scoring || service.scoreStarting)
    readonly property var result: mine ? service.scoreResult : null
    readonly property string error: mine && !service.scoring ? service.scoreError : ""
    readonly property string shown: waiting ? "waiting" : result ? "result" : error.length > 0 ? "error" : phase
    // The speed bar reads `card`: here it is the story, played whole. From memory
    // (level 2) the story stays silent while you write, like it stays hidden.
    readonly property var card: story
    readonly property var speechFields: [{ label: "story", field: "text" }]
    readonly property bool speechLocked: shown === "write" && level >= 2

    readonly property var levels: ["0", "1", "2", "auto"]
    // Fixed when the story starts, so a result that climbs does not change the screen.
    property int level: 0

    onStoryChanged: {
        phase = "read";
        pickLevel();
    }

    Component.onCompleted: pickLevel()

    Connections {
        target: rootHabloUnderstandPanel.service

        function onUnderstandLevelChanged() {
            if (rootHabloUnderstandPanel.shown === "read" || rootHabloUnderstandPanel.shown === "write")
                rootHabloUnderstandPanel.pickLevel();
        }
    }

    function pickLevel() {
        level = story ? service.storyLevelFor(story.id) : 0;
    }

    function levelName(value) {
        return t("understandLevel" + value);
    }

    function t(key) {
        return service.ui(interfaceLanguage, key);
    }

    function advance() {
        if (shown === "read") {
            phase = "write";
            answer.forceActiveFocus();
        } else if (shown === "result") {
            answer.text = "";
            service.nextStory();
        } else if (shown === "error") {
            service.scoreStory(answer.text, level);
        }
    }

    function submit() {
        if (answer.text.trim().length === 0)
            return;

        service.scoreStory(answer.text, level);
        keys.forceActiveFocus();
    }

    function mark(covered) {
        return covered === "yes" ? { text: "✓", color: st.correctColor } : covered === "partly" ? { text: "~", color: st.nearColor } : { text: "✗", color: st.wrongColor };
    }

    Item {
        id: keys

        anchors.fill: parent
        focus: true

        Keys.onPressed: event => {
            const levelIndex = [Qt.Key_F5, Qt.Key_F6, Qt.Key_F7, Qt.Key_F8].indexOf(event.key);

            if (levelIndex >= 0) {
                rootHabloUnderstandPanel.service.understandLevel = rootHabloUnderstandPanel.levels[levelIndex];
                event.accepted = true;
                return;
            }

            if (event.key === Qt.Key_Escape) {
                rootHabloUnderstandPanel.closeRequested();
            } else if (event.key === Qt.Key_Tab) {
                if (!event.isAutoRepeat)
                    rootHabloUnderstandPanel.peeking = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                rootHabloUnderstandPanel.advance();
            } else {
                return;
            }
            event.accepted = true;
        }

        Keys.onReleased: event => {
            if (event.key === Qt.Key_Tab && !event.isAutoRepeat) {
                rootHabloUnderstandPanel.peeking = false;
                event.accepted = true;
            }
        }
    }

    Column {
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            topMargin: rootHabloUnderstandPanel.st.sectionSpacing
            leftMargin: rootHabloUnderstandPanel.st.panelPadding
            rightMargin: rootHabloUnderstandPanel.st.panelPadding
        }
        spacing: rootHabloUnderstandPanel.st.sectionSpacing

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: rootHabloUnderstandPanel.st.accentKeySpacing

            Repeater {
                model: rootHabloUnderstandPanel.levels

                Rectangle {
                    id: levelButton

                    required property string modelData
                    required property int index
                    readonly property bool active: rootHabloUnderstandPanel.service.understandLevel === modelData

                    width: Math.max(rootHabloUnderstandPanel.st.levelButtonWidth, levelLabel.implicitWidth + rootHabloUnderstandPanel.st.tabPadding * 2)
                    height: rootHabloUnderstandPanel.st.languageButtonHeight
                    radius: rootHabloUnderstandPanel.st.controlRadius
                    color: active ? rootHabloUnderstandPanel.st.levelActiveColor : levelHover.hovered ? rootHabloUnderstandPanel.st.hoverColor : "transparent"
                    border.width: 1
                    border.color: active ? rootHabloUnderstandPanel.st.accentColor : rootHabloUnderstandPanel.st.borderColor

                    HoverHandler {
                        id: levelHover

                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: rootHabloUnderstandPanel.service.understandLevel = levelButton.modelData
                    }

                    // Auto says what it picked for this story.
                    Text {
                        id: levelLabel

                        anchors.centerIn: parent
                        text: "F" + (levelButton.index + 5) + " " + (levelButton.modelData === "auto" ? rootHabloUnderstandPanel.t("auto") + (levelButton.active ? " · " + rootHabloUnderstandPanel.levelName(String(rootHabloUnderstandPanel.level)) : "") : rootHabloUnderstandPanel.levelName(levelButton.modelData))
                        color: levelButton.active ? rootHabloUnderstandPanel.st.accentColor : rootHabloUnderstandPanel.st.secondaryTextColor
                        font.pixelSize: rootHabloUnderstandPanel.st.headerPixelSize
                    }
                }
            }
        }

        Item {
            width: parent.width
            height: rootHabloUnderstandPanel.st.languageButtonHeight

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: rootHabloUnderstandPanel.service.languageName + " · " + rootHabloUnderstandPanel.t("understand")
                color: rootHabloUnderstandPanel.st.secondaryTextColor
                font.pixelSize: rootHabloUnderstandPanel.st.headerPixelSize
                font.bold: true
            }

            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: rootHabloUnderstandPanel.service.stories.length > 0 ? rootHabloUnderstandPanel.t("story") + " " + (rootHabloUnderstandPanel.service.storyIndex % rootHabloUnderstandPanel.service.stories.length + 1) + " / " + rootHabloUnderstandPanel.service.stories.length : ""
                color: rootHabloUnderstandPanel.st.secondaryTextColor
                font.pixelSize: rootHabloUnderstandPanel.st.headerPixelSize
            }
        }

        Text {
            visible: !rootHabloUnderstandPanel.story
            width: parent.width
            text: rootHabloUnderstandPanel.t("storiesNone")
            color: rootHabloUnderstandPanel.st.secondaryTextColor
            font.pixelSize: rootHabloUnderstandPanel.st.bodyPixelSize
            horizontalAlignment: Text.AlignHCenter
        }

        // Reading, and still there while you write below level 2: this is about
        // understanding, not memory. Tab shows the English at level 0 only.
        HabloCard {
            visible: !!rootHabloUnderstandPanel.story && (rootHabloUnderstandPanel.shown === "read" || (rootHabloUnderstandPanel.shown === "write" && rootHabloUnderstandPanel.level < 2))
            width: parent.width
            st: rootHabloUnderstandPanel.st

            Text {
                width: parent.width
                text: rootHabloUnderstandPanel.story ? rootHabloUnderstandPanel.story.title : ""
                color: rootHabloUnderstandPanel.st.accentColor
                font.pixelSize: rootHabloUnderstandPanel.st.attemptPixelSize
                horizontalAlignment: Text.AlignHCenter
            }

            Text {
                width: parent.width
                text: !rootHabloUnderstandPanel.story ? "" : rootHabloUnderstandPanel.peeking && rootHabloUnderstandPanel.level === 0 ? rootHabloUnderstandPanel.story.english : rootHabloUnderstandPanel.story.text
                color: rootHabloUnderstandPanel.st.primaryTextColor
                font.pixelSize: rootHabloUnderstandPanel.st.bodyPixelSize
                font.letterSpacing: rootHabloUnderstandPanel.st.bodyLetterSpacing
                lineHeight: rootHabloUnderstandPanel.st.storyLineHeight
                wrapMode: Text.WordWrap
            }
        }

        // Writing. The story is gone; that is the point.
        HabloCard {
            visible: rootHabloUnderstandPanel.shown === "write"
            width: parent.width
            st: rootHabloUnderstandPanel.st

            Text {
                width: parent.width
                text: rootHabloUnderstandPanel.t("understandAsk" + rootHabloUnderstandPanel.level)
                color: rootHabloUnderstandPanel.st.secondaryTextColor
                font.pixelSize: rootHabloUnderstandPanel.st.metaPixelSize
                wrapMode: Text.WordWrap
            }

            Rectangle {
                width: parent.width
                height: rootHabloUnderstandPanel.st.answerBoxHeight
                radius: rootHabloUnderstandPanel.st.controlRadius
                color: "transparent"
                border.width: 1
                border.color: answer.activeFocus ? rootHabloUnderstandPanel.st.accentColor : rootHabloUnderstandPanel.st.borderColor

                TextEdit {
                    id: answer

                    anchors.fill: parent
                    anchors.margins: rootHabloUnderstandPanel.st.cardPadding
                    color: rootHabloUnderstandPanel.st.primaryTextColor
                    font.pixelSize: rootHabloUnderstandPanel.st.bodyPixelSize
                    wrapMode: TextEdit.Wrap
                    selectByMouse: true
                    clip: true

                    Keys.onPressed: event => {
                        if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && (event.modifiers & Qt.ControlModifier)) {
                            rootHabloUnderstandPanel.submit();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Escape) {
                            rootHabloUnderstandPanel.phase = "read";
                            keys.forceActiveFocus();
                            event.accepted = true;
                        }
                    }
                }
            }

            Text {
                width: parent.width
                text: answer.text.length + " / 1500"
                color: answer.text.length > 1500 ? rootHabloUnderstandPanel.st.wrongColor : rootHabloUnderstandPanel.st.secondaryTextColor
                font.pixelSize: rootHabloUnderstandPanel.st.hintPixelSize
                horizontalAlignment: Text.AlignRight
            }
        }

        HabloCard {
            visible: rootHabloUnderstandPanel.shown === "waiting" || rootHabloUnderstandPanel.shown === "error"
            width: parent.width
            st: rootHabloUnderstandPanel.st

            Text {
                width: parent.width
                text: rootHabloUnderstandPanel.shown === "error" ? rootHabloUnderstandPanel.t("understandFailed") + " " + rootHabloUnderstandPanel.error : rootHabloUnderstandPanel.t("understandWaiting")
                color: rootHabloUnderstandPanel.shown === "error" ? rootHabloUnderstandPanel.st.wrongColor : rootHabloUnderstandPanel.st.primaryTextColor
                font.pixelSize: rootHabloUnderstandPanel.st.bodyPixelSize
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }

            Text {
                width: parent.width
                text: rootHabloUnderstandPanel.service.scoreSummary
                color: rootHabloUnderstandPanel.st.secondaryTextColor
                font.pixelSize: rootHabloUnderstandPanel.st.carnetBodyPixelSize
                font.italic: true
                wrapMode: Text.WordWrap
            }
        }

        // The result: what you got, what you missed, and your French.
        HabloCard {
            id: resultCard

            visible: rootHabloUnderstandPanel.shown === "result"
            width: parent.width
            st: rootHabloUnderstandPanel.st

            readonly property var points: rootHabloUnderstandPanel.result ? rootHabloUnderstandPanel.result.points : []
            readonly property var mistakes: rootHabloUnderstandPanel.result ? rootHabloUnderstandPanel.result.mistakes : []

            Text {
                width: parent.width
                text: rootHabloUnderstandPanel.result ? rootHabloUnderstandPanel.t("understandScore").replace("%1", Math.round(rootHabloUnderstandPanel.result.score * 100)) : ""
                color: !rootHabloUnderstandPanel.result ? "transparent" : rootHabloUnderstandPanel.result.score >= 1 ? rootHabloUnderstandPanel.st.correctColor : rootHabloUnderstandPanel.result.score >= 0.5 ? rootHabloUnderstandPanel.st.nearColor : rootHabloUnderstandPanel.st.wrongColor
                font.pixelSize: rootHabloUnderstandPanel.st.attemptPixelSize
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
            }

            Repeater {
                model: resultCard.points

                Row {
                    id: pointRow

                    required property var modelData
                    readonly property var sign: rootHabloUnderstandPanel.mark(modelData.covered)

                    width: parent.width
                    spacing: rootHabloUnderstandPanel.st.accentKeySpacing * 2

                    Text {
                        width: rootHabloUnderstandPanel.st.carnetMarkWidth
                        text: pointRow.sign.text
                        color: pointRow.sign.color
                        font.pixelSize: rootHabloUnderstandPanel.st.carnetBodyPixelSize
                        font.bold: true
                    }

                    Column {
                        width: parent.width - rootHabloUnderstandPanel.st.carnetMarkWidth - parent.spacing

                        Text {
                            width: parent.width
                            text: pointRow.modelData.point
                            color: rootHabloUnderstandPanel.st.primaryTextColor
                            font.pixelSize: rootHabloUnderstandPanel.st.carnetBodyPixelSize
                            wrapMode: Text.WordWrap
                        }

                        Text {
                            visible: text.length > 0 && pointRow.modelData.covered !== "yes"
                            width: parent.width
                            text: pointRow.modelData.note
                            color: rootHabloUnderstandPanel.st.secondaryTextColor
                            font.pixelSize: rootHabloUnderstandPanel.st.headerPixelSize
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }

            Text {
                visible: resultCard.mistakes.length > 0
                width: parent.width
                text: rootHabloUnderstandPanel.t("understandMistakes")
                color: rootHabloUnderstandPanel.st.secondaryTextColor
                font.pixelSize: rootHabloUnderstandPanel.st.headerPixelSize
                font.bold: true
            }

            Repeater {
                model: resultCard.mistakes

                Column {
                    id: mistakeRow

                    required property var modelData

                    width: parent.width

                    Text {
                        width: parent.width
                        textFormat: Text.StyledText
                        text: "<s>" + mistakeRow.modelData.wrong.replace(/&/g, "&amp;").replace(/</g, "&lt;") + "</s>  →  <b>" + mistakeRow.modelData.right.replace(/&/g, "&amp;").replace(/</g, "&lt;") + "</b>"
                        color: rootHabloUnderstandPanel.st.primaryTextColor
                        font.pixelSize: rootHabloUnderstandPanel.st.carnetBodyPixelSize
                        wrapMode: Text.WordWrap
                    }

                    Text {
                        width: parent.width
                        text: mistakeRow.modelData.why
                        color: rootHabloUnderstandPanel.st.secondaryTextColor
                        font.pixelSize: rootHabloUnderstandPanel.st.headerPixelSize
                        wrapMode: Text.WordWrap
                    }
                }
            }

            // Where this story goes next, so the level is never a surprise.
            Text {
                width: parent.width
                text: !rootHabloUnderstandPanel.result || !rootHabloUnderstandPanel.story ? "" : rootHabloUnderstandPanel.t("understandNext").replace("%1", rootHabloUnderstandPanel.levelName(String(rootHabloUnderstandPanel.level))).replace("%2", rootHabloUnderstandPanel.levelName(String(rootHabloUnderstandPanel.service.storyLevelFor(rootHabloUnderstandPanel.story.id))))
                color: rootHabloUnderstandPanel.st.secondaryTextColor
                font.pixelSize: rootHabloUnderstandPanel.st.headerPixelSize
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }

            Text {
                visible: !!rootHabloUnderstandPanel.result && rootHabloUnderstandPanel.level >= 1 && rootHabloUnderstandPanel.result.language !== "fr"
                width: parent.width
                text: rootHabloUnderstandPanel.t("understandEnglishNoClimb")
                color: rootHabloUnderstandPanel.st.nearColor
                font.pixelSize: rootHabloUnderstandPanel.st.headerPixelSize
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }

            Text {
                width: parent.width
                text: rootHabloUnderstandPanel.result ? rootHabloUnderstandPanel.result.comment : ""
                color: rootHabloUnderstandPanel.st.accentColor
                font.pixelSize: rootHabloUnderstandPanel.st.headerPixelSize
                font.italic: true
                wrapMode: Text.WordWrap
            }
        }

        Text {
            width: parent.width
            text: rootHabloUnderstandPanel.t({
                    read: "hintUnderstandRead",
                    write: "hintUnderstandWrite",
                    waiting: "hintUnderstandWaiting",
                    error: "hintUnderstandError",
                    result: "hintUnderstandResult"
                }[rootHabloUnderstandPanel.shown])
            color: rootHabloUnderstandPanel.st.secondaryTextColor
            font.pixelSize: rootHabloUnderstandPanel.st.hintPixelSize
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
        }
    }
}
