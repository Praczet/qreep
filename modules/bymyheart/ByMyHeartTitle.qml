import QtQuick

// The title, word by word, so you can ask how a word is said. No Quickshell in here:
// tests/tst_bymyheart_title.qml.
Item {
    id: rootByMyHeartTitle

    required property QtObject st
    required property QtObject cues
    property string title: ""
    // While the lector says it.
    property bool speaking: false
    // Every word, as ByMyHeartCues counts them: `place` is what the meaning is asked by.
    readonly property var words: cues.words([{ text: title }])
    // A long one gets smaller, so its last words are still there to click.
    readonly property int pixelSize: Math.max(st.titlePixelSize * 0.55, Math.min(st.titlePixelSize, Math.floor(st.titlePixelSize * width / Math.max(1, full.advanceWidth + 4))))

    signal wordClicked(var word, Item item)

    implicitHeight: row.height
    clip: true

    TextMetrics {
        id: full

        text: rootByMyHeartTitle.title
        font.pixelSize: rootByMyHeartTitle.st.titlePixelSize
        font.weight: Font.Light
    }

    TextMetrics {
        id: space

        text: "n n"
        font.pixelSize: rootByMyHeartTitle.pixelSize
        font.weight: Font.Light
    }

    TextMetrics {
        id: noSpace

        text: "nn"
        font: space.font
    }

    Row {
        id: row

        spacing: space.advanceWidth - noSpace.advanceWidth

        Repeater {
            model: rootByMyHeartTitle.words

            Text {
                id: titleWord

                required property var modelData

                text: modelData.text
                textFormat: Text.PlainText
                color: rootByMyHeartTitle.speaking || mouse.containsMouse ? rootByMyHeartTitle.st.accentColor : rootByMyHeartTitle.st.textColor
                font.pixelSize: rootByMyHeartTitle.pixelSize
                font.weight: Font.Light

                Behavior on color {
                    ColorAnimation {
                        duration: 260
                    }
                }

                MouseArea {
                    id: mouse

                    anchors.fill: parent
                    enabled: titleWord.modelData.spoken
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: rootByMyHeartTitle.wordClicked(titleWord.modelData, titleWord)
                }
            }
        }
    }
}
