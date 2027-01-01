import QtQuick
import "../places"

// The interview in the card beside the shelves: what was asked and said, the open question with your line under it, and
// what it has of the recipe so far. QookbookBody has the keys; they come as `keyed`, before the line gets them.
Item {
    id: rootQookbookTalk

    required property QtObject st
    required property QtObject interview
    // Who asks, such as "claude".
    property string ai: ""
    property string complaint: ""
    property bool showKeys: false
    readonly property var turns: interview.talk ? interview.talk.turns : []
    readonly property var have: interview.talk ? interview.talk.have : []
    readonly property bool isEnough: interview.talk !== null && interview.talk.enough

    signal keyed(var event)

    // It cannot have the keyboard any earlier.
    onVisibleChanged: {
        if (visible)
            takeFocus();
    }

    function takeFocus() {
        line.forceActiveFocus();
    }

    // The open question is always the last thing you see.
    function follow() {
        flick.contentY = Math.max(0, talk.height - flick.height);
    }

    component Small: Text {
        color: rootQookbookTalk.st.dimColor
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        font.pixelSize: 15
    }

    component Caps: Text {
        color: rootQookbookTalk.st.textColor
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.family: rootQookbookTalk.st.capsFamily
        font.letterSpacing: 1
    }

    Column {
        id: heading

        width: parent.width
        spacing: 6

        Caps {
            width: parent.width
            font.pixelSize: 40
            text: (rootQookbookTalk.interview.title || "A recipe from memory").toUpperCase()
        }
        Small {
            objectName: "state"
            width: parent.width
            maximumLineCount: 3
            elide: Text.ElideRight
            color: rootQookbookTalk.complaint ? rootQookbookTalk.st.errorColor : rootQookbookTalk.isEnough ? rootQookbookTalk.st.accentColor : rootQookbookTalk.st.dimColor
            text: rootQookbookTalk.complaint ? rootQookbookTalk.complaint
                : rootQookbookTalk.isEnough ? "This is enough for a recipe. Ctrl+Enter writes it down, or go on answering."
                : rootQookbookTalk.turns.length > 1 ? "Ctrl+Enter writes the recipe down when you have said it all. What you do not know stays a question mark."
                : "It asks and you answer, as you would tell a friend. What you do not know stays a question mark. Your answers go to " + rootQookbookTalk.ai + "."
        }
    }

    Flickable {
        id: flick

        y: heading.height + 22
        width: parent.width - notes.width - 32
        height: parent.height - y
        contentHeight: talk.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        onHeightChanged: rootQookbookTalk.follow()

        Behavior on contentY {
            NumberAnimation {
                duration: 200
                easing.type: Easing.OutCubic
            }
        }

        Column {
            id: talk

            width: parent.width
            spacing: 20
            onHeightChanged: rootQookbookTalk.follow()

            Repeater {
                model: rootQookbookTalk.turns.slice(0, -1)

                Column {
                    id: turn

                    required property var modelData

                    width: talk.width
                    spacing: 6

                    Small {
                        width: parent.width
                        text: turn.modelData.question
                    }
                    Text {
                        x: 18
                        width: parent.width - x
                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText
                        color: turn.modelData.answer ? rootQookbookTalk.st.textColor : rootQookbookTalk.st.faintColor
                        font.pixelSize: 17
                        lineHeight: 1.15
                        text: turn.modelData.answer || "I do not know"
                    }
                }
            }

            Column {
                width: parent.width
                spacing: 12

                Text {
                    objectName: "question"
                    width: parent.width
                    wrapMode: Text.Wrap
                    textFormat: Text.PlainText
                    color: rootQookbookTalk.st.accentColor
                    font.pixelSize: 20
                    lineHeight: 1.15
                    text: rootQookbookTalk.turns.length > 0 ? rootQookbookTalk.turns[rootQookbookTalk.turns.length - 1].question : ""
                }
                Rectangle {
                    width: parent.width
                    // The first answer is a long one.
                    height: Math.max(line.height, rootQookbookTalk.turns.length > 1 ? 0 : 92) + 24
                    radius: 16
                    color: rootQookbookTalk.st.fieldColor
                    border.color: rootQookbookTalk.interview.asking ? rootQookbookTalk.st.lineColor : rootQookbookTalk.st.accentColor

                    TextEdit {
                        id: line

                        objectName: "answer"
                        x: 18
                        y: 12
                        width: parent.width - 36
                        wrapMode: TextEdit.Wrap
                        textFormat: TextEdit.PlainText
                        readOnly: rootQookbookTalk.interview.asking
                        opacity: readOnly ? 0.5 : 1
                        color: rootQookbookTalk.st.textColor
                        selectionColor: Qt.alpha(rootQookbookTalk.st.accentColor, 0.3)
                        font.pixelSize: 18

                        onTextChanged: {
                            if (text !== rootQookbookTalk.interview.typed)
                                rootQookbookTalk.interview.type(text);
                        }
                        Keys.onPressed: event => rootQookbookTalk.keyed(event)

                        Text {
                            visible: line.text.length === 0 && !line.readOnly
                            color: rootQookbookTalk.st.faintColor
                            font: line.font
                            text: rootQookbookTalk.turns.length > 1 ? "Enter with nothing here: I do not know" : "my grandmother's pancakes, with…"
                        }
                    }
                }
                Small {
                    objectName: "thinking"
                    visible: rootQookbookTalk.interview.asking
                    color: rootQookbookTalk.st.accentColor
                    text: "Thinking of the next question…"
                }
            }
        }
    }

    Connections {
        target: rootQookbookTalk.interview

        function onTypedChanged() {
            if (line.text === rootQookbookTalk.interview.typed)
                return;
            line.text = rootQookbookTalk.interview.typed;
            line.cursorPosition = line.length;
        }
    }

    Component.onCompleted: {
        line.text = interview.typed;
        line.cursorPosition = line.length;
    }

    Column {
        id: notes

        x: parent.width - width
        y: flick.y
        width: 240
        height: flick.height
        spacing: 8
        clip: true

        Caps {
            visible: rootQookbookTalk.have.length > 0
            font.pixelSize: 20
            color: rootQookbookTalk.st.accentColor
            text: "SO FAR"
        }
        Repeater {
            model: rootQookbookTalk.have

            Row {
                id: thing

                required property var modelData

                spacing: 7

                Text {
                    id: amount

                    visible: text.length > 0
                    textFormat: Text.PlainText
                    color: rootQookbookTalk.st.accentColor
                    font.pixelSize: 15
                    font.bold: text === "?"
                    text: thing.modelData.amount
                }
                Small {
                    width: notes.width - (amount.visible ? amount.width + 7 : 0)
                    color: rootQookbookTalk.st.textColor
                    text: thing.modelData.name
                }
            }
        }
        Item {
            width: 1
            height: 6
        }
        Repeater {
            model: ["^↵  write it down", "^N  another recipe"]

            PlacesKeyCap {
                required property string modelData

                pt: rootQookbookTalk.st.keyCap
                shown: rootQookbookTalk.showKeys
                text: modelData
            }
        }
    }
}
