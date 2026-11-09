import QtQuick
import Quickshell
import Quickshell.Wayland

// Look, cover, write. Enter walks look -> write -> compare -> next word; the
// word, the input and the letter comparison share one slot, so the word really
// does get covered in place. Holding Tab peeks at the English content.
PanelWindow {
    id: rootHabloPanel

    required property QtObject theme
    required property QtObject service
    property bool panelOpen: false
    property string interfaceLanguage: "fr"
    property bool presented: false
    property string phase: "look"
    property bool peeking: false
    property var result: null
    property bool peekedThisCard: false
    property real cardStartedAt: Date.now()

    signal closeRequested
    signal interfaceToggled

    readonly property QtObject st: theme.modules.hablo
    readonly property var card: service.card
    readonly property string hintKey: phase === "look" ? "hintLook" : phase === "write" ? "hintWrite" : "hintCompare"
    readonly property string verdictKey: result ? result.verdict : ""
    readonly property color verdictColor: verdictKey === "exact" ? st.correctColor : verdictKey === "accent" ? st.nearColor : st.wrongColor

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0

    WlrLayershell.namespace: "qreep-blurred-hablo"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: rootHabloPanel.panelOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Component.onCompleted: enterTimer.start()

    Timer {
        id: enterTimer

        interval: 16
        repeat: false
        onTriggered: rootHabloPanel.presented = true
    }

    function t(key) {
        return service.ui(interfaceLanguage, key);
    }

    function advance() {
        if (!card)
            return;

        if (phase === "look") {
            phase = "write";
        } else if (phase === "write") {
            if (answerInput.text.trim().length === 0)
                return;

            result = service.compare(answerInput.text, card.word);
            service.logAttempt({
                task: "cover",
                word: card.word,
                typed: answerInput.text,
                verdict: result.verdict,
                mistakes: result.target.filter(cell => cell.state !== "ok").map(cell => ({ letter: cell.letter, kind: cell.state })),
                peeked: peekedThisCard,
                durationMs: Date.now() - cardStartedAt
            });
            phase = "compare";
        } else {
            result = null;
            answerInput.text = "";
            peekedThisCard = false;
            cardStartedAt = Date.now();
            service.next();
            phase = "look";
        }
    }

    function letterColor(state) {
        if (state === "accent")
            return st.nearColor;

        return state === "ok" ? st.primaryTextColor : st.wrongColor;
    }

    MouseArea {
        anchors.fill: parent
        onClicked: rootHabloPanel.closeRequested()
    }

    Rectangle {
        id: panel

        width: Math.min(rootHabloPanel.st.panelWidth, rootHabloPanel.width - rootHabloPanel.st.screenMargin * 2)
        height: content.implicitHeight + rootHabloPanel.st.panelPadding * 2
        anchors.centerIn: parent
        radius: rootHabloPanel.st.panelRadius
        color: rootHabloPanel.st.panelColor
        border.width: 1
        border.color: rootHabloPanel.st.borderColor
        opacity: rootHabloPanel.presented && rootHabloPanel.panelOpen ? 1 : 0
        scale: rootHabloPanel.presented && rootHabloPanel.panelOpen ? 1 : 0.97

        Behavior on opacity {
            NumberAnimation {
                duration: rootHabloPanel.st.animationDuration
                easing.type: Easing.OutCubic
            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: rootHabloPanel.st.animationDuration
                easing.type: Easing.OutCubic
            }
        }

        // Swallow clicks so only the backdrop closes.
        MouseArea {
            anchors.fill: parent
        }

        Column {
            id: content

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: rootHabloPanel.st.panelPadding
            }
            spacing: rootHabloPanel.st.sectionSpacing

            Item {
                width: parent.width
                height: rootHabloPanel.st.languageButtonHeight

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: rootHabloPanel.service.languageName + " · " + rootHabloPanel.t(rootHabloPanel.phase)
                    color: rootHabloPanel.st.secondaryTextColor
                    font.pixelSize: rootHabloPanel.st.headerPixelSize
                    font.bold: true
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: rootHabloPanel.st.languageButtonWidth
                    height: rootHabloPanel.st.languageButtonHeight
                    radius: rootHabloPanel.st.controlRadius
                    color: languageHover.hovered ? rootHabloPanel.st.hoverColor : "transparent"
                    border.width: 1
                    border.color: rootHabloPanel.st.borderColor

                    HoverHandler {
                        id: languageHover

                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: rootHabloPanel.interfaceToggled()
                    }

                    Text {
                        anchors.centerIn: parent
                        text: rootHabloPanel.interfaceLanguage.toUpperCase()
                        color: rootHabloPanel.st.secondaryTextColor
                        font.pixelSize: rootHabloPanel.st.headerPixelSize
                    }
                }
            }

            Text {
                visible: !rootHabloPanel.card
                width: parent.width
                text: rootHabloPanel.service.loadError.length > 0 ? rootHabloPanel.service.loadError : rootHabloPanel.t("empty")
                color: rootHabloPanel.st.wrongColor
                font.pixelSize: rootHabloPanel.st.bodyPixelSize
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }

            // One slot, three faces.
            Item {
                visible: !!rootHabloPanel.card
                width: parent.width
                height: rootHabloPanel.st.answerSlotHeight

                Text {
                    visible: rootHabloPanel.phase === "look"
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    text: rootHabloPanel.card ? rootHabloPanel.card.word : ""
                    color: rootHabloPanel.st.primaryTextColor
                    font.pixelSize: rootHabloPanel.st.wordPixelSize
                    font.letterSpacing: rootHabloPanel.st.wordLetterSpacing
                }

                // Stays alive in every phase: it is the keyboard's only home.
                TextInput {
                    id: answerInput

                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    focus: true
                    opacity: rootHabloPanel.phase === "write" ? 1 : 0
                    readOnly: rootHabloPanel.phase !== "write"
                    horizontalAlignment: TextInput.AlignHCenter
                    color: rootHabloPanel.st.primaryTextColor
                    selectionColor: rootHabloPanel.st.accentColor
                    font.pixelSize: rootHabloPanel.st.wordPixelSize
                    font.letterSpacing: rootHabloPanel.st.wordLetterSpacing
                    inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Escape) {
                            rootHabloPanel.closeRequested();
                        } else if (event.key === Qt.Key_Tab) {
                            if (!event.isAutoRepeat) {
                                rootHabloPanel.peeking = true;
                                rootHabloPanel.peekedThisCard = true;
                            }
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            rootHabloPanel.advance();
                        } else {
                            return;
                        }
                        event.accepted = true;
                    }

                    Keys.onReleased: event => {
                        if (event.key === Qt.Key_Tab && !event.isAutoRepeat) {
                            rootHabloPanel.peeking = false;
                            event.accepted = true;
                        }
                    }

                    Rectangle {
                        anchors.top: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width * 0.6
                        height: rootHabloPanel.st.inputLineHeight
                        color: rootHabloPanel.st.accentColor
                    }
                }

                Column {
                    visible: rootHabloPanel.phase === "compare" && !!rootHabloPanel.result
                    anchors.centerIn: parent

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter

                        Repeater {
                            model: rootHabloPanel.result ? rootHabloPanel.result.target : []

                            Text {
                                required property var modelData

                                text: modelData.letter
                                color: rootHabloPanel.letterColor(modelData.state)
                                font.pixelSize: rootHabloPanel.st.wordPixelSize
                                font.letterSpacing: rootHabloPanel.st.wordLetterSpacing
                                font.underline: modelData.state !== "ok"
                            }
                        }
                    }

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: rootHabloPanel.st.attemptLetterSpacing * 3

                        Text {
                            text: rootHabloPanel.t("typed")
                            color: rootHabloPanel.st.secondaryTextColor
                            font.pixelSize: rootHabloPanel.st.metaPixelSize
                            anchors.baseline: attemptLetters.baseline
                        }

                        Row {
                            id: attemptLetters

                            Repeater {
                                model: rootHabloPanel.result ? rootHabloPanel.result.attempt : []

                                Text {
                                    required property var modelData

                                    text: modelData.letter
                                    color: rootHabloPanel.letterColor(modelData.state)
                                    font.pixelSize: rootHabloPanel.st.attemptPixelSize
                                    font.letterSpacing: rootHabloPanel.st.attemptLetterSpacing
                                    font.underline: modelData.state !== "ok"
                                }
                            }
                        }
                    }
                }
            }

            Text {
                visible: !!rootHabloPanel.card && !!rootHabloPanel.card.pronunciation
                width: parent.width
                text: rootHabloPanel.card && rootHabloPanel.card.pronunciation ? rootHabloPanel.card.pronunciation : ""
                color: rootHabloPanel.st.secondaryTextColor
                font.pixelSize: rootHabloPanel.st.pronunciationPixelSize
                horizontalAlignment: Text.AlignHCenter
            }

            Text {
                visible: !!rootHabloPanel.card
                width: parent.width
                text: {
                    if (rootHabloPanel.phase === "compare" && rootHabloPanel.result && !rootHabloPanel.peeking)
                        return rootHabloPanel.t(rootHabloPanel.verdictKey);
                    if (!rootHabloPanel.card)
                        return "";

                    return rootHabloPanel.peeking ? rootHabloPanel.card.english : rootHabloPanel.card.pos;
                }
                color: rootHabloPanel.phase === "compare" && !rootHabloPanel.peeking ? rootHabloPanel.verdictColor : rootHabloPanel.st.accentColor
                font.pixelSize: rootHabloPanel.st.metaPixelSize
                font.bold: rootHabloPanel.peeking || rootHabloPanel.phase === "compare"
                horizontalAlignment: Text.AlignHCenter
            }

            Text {
                visible: !!rootHabloPanel.card
                width: parent.width
                height: Math.max(implicitHeight, rootHabloPanel.st.bodyMinHeight)
                text: rootHabloPanel.card ? (rootHabloPanel.peeking ? rootHabloPanel.card.englishDefinition : rootHabloPanel.card.definition) : ""
                color: rootHabloPanel.st.primaryTextColor
                font.pixelSize: rootHabloPanel.st.bodyPixelSize
                font.letterSpacing: rootHabloPanel.st.bodyLetterSpacing
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }

            // The word is in the sentence, so the write phase gets the gapped one.
            Text {
                visible: !!rootHabloPanel.card
                width: parent.width
                height: Math.max(implicitHeight, rootHabloPanel.st.bodyMinHeight)
                text: {
                    const card = rootHabloPanel.card;

                    if (!card)
                        return "";
                    if (rootHabloPanel.peeking)
                        return card.sentenceEnglish;

                    return rootHabloPanel.phase === "write" ? rootHabloPanel.service.gapped(card.sentence, card.word) : card.sentence;
                }
                color: rootHabloPanel.st.secondaryTextColor
                font.pixelSize: rootHabloPanel.st.bodyPixelSize
                font.letterSpacing: rootHabloPanel.st.bodyLetterSpacing
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }

            // Held open in every phase so the card does not jump.
            Item {
                width: parent.width
                height: rootHabloPanel.st.accentKeySize

                Row {
                    visible: rootHabloPanel.phase === "write"
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: rootHabloPanel.st.accentKeySpacing

                    Repeater {
                        model: rootHabloPanel.service.accents

                        Rectangle {
                            id: accentKey

                            required property string modelData

                            width: rootHabloPanel.st.accentKeySize
                            height: rootHabloPanel.st.accentKeySize
                            radius: rootHabloPanel.st.controlRadius
                            color: accentHover.hovered ? rootHabloPanel.st.hoverColor : "transparent"
                            border.width: 1
                            border.color: rootHabloPanel.st.borderColor

                            HoverHandler {
                                id: accentHover

                                cursorShape: Qt.PointingHandCursor
                            }

                            TapHandler {
                                onTapped: answerInput.insert(answerInput.cursorPosition, accentKey.modelData)
                            }

                            Text {
                                anchors.centerIn: parent
                                text: accentKey.modelData
                                color: rootHabloPanel.st.primaryTextColor
                                font.pixelSize: rootHabloPanel.st.accentKeyPixelSize
                            }
                        }
                    }
                }
            }

            Text {
                width: parent.width
                text: rootHabloPanel.t(rootHabloPanel.hintKey)
                color: rootHabloPanel.st.secondaryTextColor
                font.pixelSize: rootHabloPanel.st.hintPixelSize
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }
        }
    }
}
