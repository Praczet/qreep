import QtQuick
import "../../components"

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
    // The drum stands still, and this is what you read.
    property bool calm: true
    // The step whose picture is chosen, or -1.
    property int chosen: -1

    signal wordClicked(int index, string word, Item item)
    signal pictureClicked(int step)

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

    function coloured(html) {
        const open = (colour, more) => "<span style=\"color:" + Qt.color(colour).toString() + more + "\">";

        // The tool escapes everything the file says, so these tags are only its own.
        return html.replace(/<k>/g, open(st.keywordColor, "")).replace(/<[qn]>/g, open(st.valueColor, "")).replace(/<r>/g, open(st.commentColor, ";font-style:italic")).replace(/<\/[kqnrcl]>/g, "</span>").replace(/<c>/g, "<span style=\"font-family:'" + st.codeFamily + "';font-size:" + Math.round(st.tablePixelSize * 0.86) + "px;color:" + Qt.color(st.codeColor).toString() + "\">").replace(/<l>/g, "<span style=\"text-decoration:underline\">");
    }

    // Where a height of the flat passage is on the drum.
    function roll(height) {
        if (!drum)
            return { y: height, squash: 1, narrow: 1 };
        const spot = drum.roll(middle - implicitHeight / 2 + height);
        return { y: view + spot.y, squash: spot.squash, narrow: spot.narrow };
    }

    function roundOf(step) {
        for (let index = 0; index < rounds.count; index += 1) {
            const one = rounds.itemAt(index);
            if (one && one.modelData.step === step)
                return one.round;
        }
        return null;
    }

    // The lines of a block exist only after the repeater made them, and so does the first
    // word of a step, which its picture stands beside.
    property var panes: []
    property var pictured: []

    onCellsChanged: {
        panes = [];
        pictured = [];
        Qt.callLater(findPanes);
    }
    Component.onCompleted: findPanes()

    function findPanes() {
        panes = cues.panes(cells).map(pane => {
            const lines = [];
            for (let place = pane.first; place <= pane.last; place += 1)
                lines.push(repeater.itemAt(place));
            return lines;
        }).filter(lines => lines.every(line => line !== null));
        pictured = steps.map((step, index) => ({
                    step: index,
                    pictures: step.diagram ? [] : step.pictures || [],
                    glyph: step.diagram ? "󱁉" : "",
                    word: step.pictures || step.diagram ? repeater.itemAt(cells.findIndex(cell => cell.number >= 0 && cell.word.step === index)) : null
                })).filter(one => one.word !== null);
    }

    // One pane per code block or table. The lines bend one by one; the pane follows its two ends.
    Repeater {
        model: rootByMyHeartPassage.panes

        Rectangle {
            required property var modelData
            readonly property Item first: modelData[0]
            readonly property Item last: modelData[modelData.length - 1]
            readonly property real start: first ? first.y - rootByMyHeartPassage.st.panePaddingY : 0
            readonly property real end: last ? last.y + last.height + rootByMyHeartPassage.st.panePaddingY : 0
            readonly property real wide: modelData.reduce((most, line) => Math.max(most, line ? line.textWidth : 0), 0) + rootByMyHeartPassage.st.panePaddingX * 2
            readonly property var from: rootByMyHeartPassage.roll(start)
            readonly property var to: rootByMyHeartPassage.roll(end)
            readonly property var centre: rootByMyHeartPassage.roll((start + end) / 2)

            x: (1 - centre.narrow) * flow.width / 2
            y: from.y
            width: wide * centre.narrow
            height: Math.max(0, to.y - from.y)
            radius: Math.min(rootByMyHeartPassage.st.paneRadius, height / 2)
            opacity: rootByMyHeartPassage.light * centre.squash
            visible: height > 1
            border.width: 1
            border.color: rootByMyHeartPassage.st.paneRimColor
            gradient: Gradient {
                GradientStop { position: 0; color: rootByMyHeartPassage.st.paneTopColor }
                GradientStop { position: 1; color: rootByMyHeartPassage.st.paneBottomColor }
            }
        }
    }

    // Left of the text, one for each block that has pictures, or a diagram. They do not bend: they get
    // smaller on the way round.
    Repeater {
        id: rounds

        model: rootByMyHeartPassage.pictured

        QyPicture {
            required property var modelData
            readonly property var spot: rootByMyHeartPassage.roll(modelData.word ? modelData.word.y + modelData.word.height / 2 : 0)

            x: -width - 16
            y: spot.y - height / 2
            pictures: modelData.pictures
            glyph: modelData.glyph
            size: rootByMyHeartPassage.st.pictureSize
            tone: rootByMyHeartPassage.st.accentColor
            iconFontFamily: rootByMyHeartPassage.st.codeFamily
            chosen: rootByMyHeartPassage.chosen === modelData.step
            opacity: rootByMyHeartPassage.light * spot.squash
            scale: spot.squash * near
            visible: spot.squash > 0.05

            property real near: rootByMyHeartPassage.calm ? 1 : 0.45

            Behavior on near {
                NumberAnimation {
                    duration: 380
                    easing.type: Easing.OutBack
                }
            }

            onClicked: rootByMyHeartPassage.pictureClicked(modelData.step)
        }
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
            // Made in the background, the lines of a passage come a few at a time, and the last
            // ones after the passage says it is complete.
            onItemAdded: Qt.callLater(rootByMyHeartPassage.findPanes)

            Item {
                id: cell

                required property var modelData
                readonly property int index: modelData.number
                readonly property var word: modelData.word
                readonly property real textWidth: isTable ? row.width : whole.implicitWidth
                readonly property bool isCode: word.kind === "code"
                readonly property bool isTable: word.kind === "table"
                readonly property bool isHeading: word.kind === "heading"
                // The mark of a task is a ring.
                readonly property bool isTask: word.state !== undefined && word.start === true
                readonly property bool isOver: word.state === "done" || word.state === "canceled"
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

                    width: cell.word.indent ? cell.word.indent : cell.index < 0 || cell.isCode || cell.isTable ? flow.width : (cell.isTask ? rootByMyHeartPassage.st.taskSize + 4 : whole.implicitWidth) + (space.advanceWidth - noSpace.advanceWidth)
                    // One pixel: a Flow skips an item without a height.
                    height: cell.index < 0 ? cell.word.gap || 1 : cell.isTable ? Math.max(1, row.height) : Math.round(cell.isCode ? cell.size * 1.45 : (cell.isHeading ? cell.size : rootByMyHeartPassage.pixelSize) * rootByMyHeartPassage.st.lineHeight)
                    opacity: rootByMyHeartPassage.spokenStep < 0 || rootByMyHeartPassage.spokenStep === cell.word.step ? 1 : 0.32

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 260
                        }
                    }

                    Text {
                        id: whole

                        readonly property bool colours: cell.isCode && cell.word.html.length > 0

                        x: cell.isCode ? rootByMyHeartPassage.st.panePaddingX : 0
                        anchors.verticalCenter: parent.verticalCenter
                        text: colours ? rootByMyHeartPassage.coloured(cell.word.html) : cell.isTable || cell.isTask ? "" : cell.word.text
                        textFormat: colours ? Text.RichText : Text.PlainText
                        color: cell.peeked ? rootByMyHeartPassage.st.peekColor : rootByMyHeartPassage.front && wordMouse.containsMouse && cell.look === "full" && cell.word.spoken ? rootByMyHeartPassage.st.accentColor : cell.isOver ? rootByMyHeartPassage.st.dimColor : cell.isCode || cell.word.style === "c" ? rootByMyHeartPassage.st.codeColor : rootByMyHeartPassage.st.textColor
                        font.family: cell.isCode || cell.word.style === "c" ? rootByMyHeartPassage.st.codeFamily : Qt.application.font.family
                        font.features: cell.isCode || cell.word.style === "c" ? ({ calt: 0, liga: 0 }) : ({})
                        font.pixelSize: cell.size
                        font.weight: cell.word.style === "b" ? Font.DemiBold : cell.isCode || cell.word.style === "c" ? Font.Normal : Font.Light
                        font.italic: cell.word.style === "i"
                        font.underline: cell.word.style === "l"
                        font.strikeout: cell.word.state === "canceled"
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

                    Loader {
                        active: cell.isTask
                        anchors.verticalCenter: parent.verticalCenter

                        sourceComponent: QyTask {
                            task: cell.word.state
                            tone: rootByMyHeartPassage.st.accentColor
                            size: rootByMyHeartPassage.st.taskSize
                        }
                    }

                    // One row of a table. Its cells wrap; the columns are the same in every row.
                    Loader {
                        id: row

                        active: cell.isTable
                        x: rootByMyHeartPassage.st.panePaddingX || 0

                        sourceComponent: Item {
                            readonly property int gap: rootByMyHeartPassage.st.columnGap
                            readonly property var widths: rootByMyHeartPassage.cues.widths(cell.word.columns, flow.width - rootByMyHeartPassage.st.panePaddingX * 2 - gap * (cell.word.columns.length - 1), letter.advanceWidth / 10)

                            width: widths.reduce((all, one) => all + one + gap, -gap)
                            height: line.height + (cell.word.head ? 18 : 12)

                            TextMetrics {
                                id: letter

                                text: "nnnnnnnnnn"
                                font.pixelSize: rootByMyHeartPassage.st.tablePixelSize
                                font.weight: Font.Light
                            }

                            Row {
                                id: line

                                y: 6
                                spacing: parent.gap

                                Repeater {
                                    model: cell.word.cells

                                    Text {
                                        required property string modelData
                                        required property int index
                                        readonly property string align: cell.word.columns[index]?.align ?? ""

                                        width: line.parent.widths[index] || 0
                                        text: rootByMyHeartPassage.coloured(modelData)
                                        textFormat: Text.RichText
                                        wrapMode: Text.Wrap
                                        horizontalAlignment: align === "right" ? Text.AlignRight : align === "center" ? Text.AlignHCenter : Text.AlignLeft
                                        color: cell.word.head ? rootByMyHeartPassage.st.accentColor : rootByMyHeartPassage.st.textColor
                                        font.pixelSize: rootByMyHeartPassage.st.tablePixelSize
                                        font.weight: cell.word.head ? Font.Normal : Font.Light
                                        // No ligatures: "->" must look like what you have to type.
                                        font.features: ({ calt: 0, liga: 0 })
                                    }
                                }
                            }

                            Rectangle {
                                visible: cell.word.head
                                y: parent.height - 4
                                width: parent.width
                                height: 1
                                color: rootByMyHeartPassage.st.paneRimColor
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
