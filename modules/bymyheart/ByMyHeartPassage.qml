import QtQuick

// One passage, word by word. Every word keeps its place at every stage, so the text
// dissolves where it stands and your memory of where a word was keeps working.
Item {
    id: rootByMyHeartPassage

    required property QtObject st
    required property QtObject cues
    property var steps: []
    property int stage: 0
    property int round: 0
    // The step the lector is reading (-1: none).
    property int spokenStep: -1
    // Word numbers you uncovered: true by finishing a step, "peek" by asking for help.
    property var revealed: ({})
    readonly property bool verse: steps.length > 1 && verseText
    property bool verseText: false
    readonly property var words: cues.words(steps)
    readonly property var cells: cues.cells(words, verse)
    // The next word you owe, or -1.
    property int cursor: -1
    // A file keeps one size; only a learned text may grow when it is short.
    property bool reading: false
    readonly property int pixelSize: reading || words.length > st.longPassage ? st.smallTextPixelSize : st.textPixelSize

    // On the drum: where the middle of this passage lies along the paper, where the middle
    // of the view is, and how much light it gets. Without a drum the text is flat.
    property QtObject drum: null
    property real middle: 0
    property real view: 0
    property real light: 1
    property bool front: true

    signal wordClicked(int index, string word, Item item)

    implicitHeight: flow.implicitHeight

    // Middle of a step, from the top of the passage.
    function stepMiddle(step) {
        let top = -1;
        let bottom = 0;

        for (let index = 0; index < cells.length; index += 1) {
            const cell = repeater.itemAt(index);
            if (cell && cell.index >= 0 && cell.word.step === step) {
                top = top < 0 ? cell.y : top;
                bottom = cell.y + cell.height;
            }
        }
        return top < 0 ? 0 : (top + bottom) / 2;
    }

    // Outside the text, so the space between words is the font's own.
    TextMetrics {
        id: space

        text: "n n"
        font.pixelSize: rootByMyHeartPassage.pixelSize
        font.weight: Font.Light
    }

    TextMetrics {
        id: noSpace

        text: "nn"
        font: space.font
    }

    Flow {
        id: flow

        width: parent.width

        Repeater {
            id: repeater

            model: rootByMyHeartPassage.cells

            Item {
                id: cell

                required property var modelData
                readonly property int index: modelData.number
                readonly property var word: modelData.word
                readonly property bool isCode: word.kind === "code"
                readonly property bool isHeading: word.kind === "heading"
                readonly property int size: isCode ? rootByMyHeartPassage.st.codePixelSize : isHeading ? rootByMyHeartPassage.st.headingPixelSizes[Math.min(2, word.level - 1)] : word.style === "c" ? Math.round(rootByMyHeartPassage.pixelSize * 0.84) : rootByMyHeartPassage.pixelSize

                // Every word bends with its row: the drum is round, not a tilted card.
                readonly property real along: rootByMyHeartPassage.middle - rootByMyHeartPassage.implicitHeight / 2 + y + height / 2
                readonly property var spot: rootByMyHeartPassage.drum ? rootByMyHeartPassage.drum.roll(along) : null

                width: place.width
                height: place.height
                opacity: rootByMyHeartPassage.light * (spot ? spot.squash : 1)
                transform: [
                    Scale {
                        origin.x: cell.width / 2
                        origin.y: cell.height / 2
                        xScale: cell.spot ? cell.spot.narrow : 1
                        yScale: cell.spot ? cell.spot.squash : 1
                    },
                    Translate {
                        x: cell.spot ? (cell.spot.narrow - 1) * (cell.x + cell.width / 2 - flow.width / 2) : 0
                        y: cell.spot ? rootByMyHeartPassage.view + cell.spot.y - cell.y - cell.height / 2 : 0
                    }
                ]
                readonly property string look: rootByMyHeartPassage.revealed[index] ? "full" : rootByMyHeartPassage.cues.look(word, index, rootByMyHeartPassage.stage, rootByMyHeartPassage.round)
                readonly property bool peeked: rootByMyHeartPassage.revealed[index] === "peek"

                Item {
                    id: place

                    width: cell.word.indent ? cell.word.indent : cell.index < 0 || cell.isCode ? flow.width : whole.implicitWidth + (space.advanceWidth - noSpace.advanceWidth)
                    // One pixel: a Flow skips an item without a height.
                    height: cell.index < 0 ? cell.word.gap || 1 : Math.round(cell.isCode ? cell.size * 1.45 : (cell.isHeading ? cell.size : rootByMyHeartPassage.pixelSize) * rootByMyHeartPassage.st.lineHeight)
                    opacity: rootByMyHeartPassage.spokenStep < 0 || rootByMyHeartPassage.spokenStep === cell.word.step ? 1 : 0.32

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 260
                        }
                    }

                    Text {
                        id: whole

                        anchors.verticalCenter: parent.verticalCenter
                        text: cell.word.text
                        textFormat: Text.PlainText
                        color: cell.peeked ? rootByMyHeartPassage.st.peekColor : rootByMyHeartPassage.front && wordMouse.containsMouse && cell.look === "full" && cell.word.spoken ? rootByMyHeartPassage.st.accentColor : cell.isCode || cell.word.style === "c" ? rootByMyHeartPassage.st.codeColor : rootByMyHeartPassage.st.textColor
                        font.family: cell.isCode || cell.word.style === "c" ? "monospace" : Qt.application.font.family
                        font.pixelSize: cell.size
                        font.weight: cell.word.style === "b" ? Font.DemiBold : cell.isCode || cell.word.style === "c" ? Font.Normal : Font.Light
                        font.italic: cell.word.style === "i"
                        font.underline: cell.word.style === "l"
                        opacity: cell.look === "full" ? 1 : 0

                        // Words go one here, one there, not in a row. They come back at once.
                        Behavior on opacity {
                            SequentialAnimation {
                                PauseAnimation {
                                    duration: cell.look === "full" ? 0 : Math.round(rootByMyHeartPassage.cues.scatter(cell.index, 3) * rootByMyHeartPassage.st.dissolveDuration)
                                }

                                NumberAnimation {
                                    duration: cell.look === "full" ? 180 : rootByMyHeartPassage.st.dissolveDuration
                                    easing.type: Easing.OutCubic
                                }
                            }
                        }
                    }

                    Text {
                        id: firstLetter

                        anchors.verticalCenter: parent.verticalCenter
                        text: rootByMyHeartPassage.cues.letter(cell.word.text)
                        textFormat: Text.PlainText
                        color: whole.color
                        font: whole.font
                        opacity: cell.look === "letter" ? 1 : 0
                    }

                    // Where a hidden word stands. The next one you owe is in colour.
                    Rectangle {
                        objectName: "gap"
                        readonly property bool owed: cell.index >= 0 && cell.index === rootByMyHeartPassage.cursor

                        x: cell.look === "letter" ? firstLetter.width + 2 : 0
                        y: parent.height * 0.76
                        width: Math.max(owed ? 10 : 0, whole.implicitWidth - x - 2)
                        height: owed ? 2 : 1
                        radius: 1
                        color: owed ? rootByMyHeartPassage.st.accentColor : rootByMyHeartPassage.st.gapColor
                        opacity: owed ? 1 : cell.look === "letter" || cell.look === "gap" ? 1 : 0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: 260
                            }
                        }
                    }

                    MouseArea {
                        id: wordMouse

                        anchors.fill: parent
                        enabled: cell.word.spoken && (!cell.spot || cell.spot.squash > 0.15)
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: rootByMyHeartPassage.wordClicked(cell.index, cell.word.text, place)
                    }
                }
            }
        }
    }
}
