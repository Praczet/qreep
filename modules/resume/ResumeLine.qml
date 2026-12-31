import QtQuick

// Todos that have a day, hung on a line like washing: late ones on the left, then today's,
// then what the coming week brings. The line sways, each note swings a little on its own
// string, and the one you choose gets a push. No Quickshell imports.
Item {
    id: rootResumeLine

    required property QtObject rt
    // [{ head, body, file, where, tone }] from ResumeText.todo(), in the order of their days.
    property var notes: []
    property string iconFont: ""
    property int selected: -1
    property bool running: false
    property real sway: 0

    readonly property real slotWidth: notes.length > 0 ? width / notes.length : width
    readonly property real noteWidth: Math.min(rt.noteWidth, slotWidth - 22)

    signal chosen(int index)
    signal opened(int index)

    implicitHeight: rt.noteLineHeight

    NumberAnimation on sway {
        from: 0
        to: 2 * Math.PI
        duration: 9000
        loops: Animation.Infinite
        running: rootResumeLine.running
    }

    onSwayChanged: canvas.requestPaint()
    onNotesChanged: canvas.requestPaint()

    // Where the line is at x. The notes ask too, so they stay on it.
    function lineY(x) {
        const t = x / Math.max(1, width);

        return 24 + 9 * Math.sin(t * 2 * Math.PI * 1.5) + 3 * Math.sin(t * 7 + sway);
    }

    function toneColor(tone) {
        return tone === "error" ? rt.errorColor : tone === "waiting" ? rt.waitingColor : rt.dimColor;
    }

    Canvas {
        id: canvas

        width: parent.width
        height: 48

        onPaint: {
            const ctx = getContext("2d");
            const c = rootResumeLine.rt.threadColor;
            const fade = ctx.createLinearGradient(0, 0, width, 0);

            ctx.reset();
            fade.addColorStop(0, Qt.rgba(c.r, c.g, c.b, 0));
            fade.addColorStop(0.12, c);
            fade.addColorStop(0.88, c);
            fade.addColorStop(1, Qt.rgba(c.r, c.g, c.b, 0));
            ctx.strokeStyle = fade;
            ctx.lineWidth = 1.5;
            ctx.beginPath();
            ctx.moveTo(0, rootResumeLine.lineY(0));
            for (let x = 8; x <= width; x += 8)
                ctx.lineTo(x, rootResumeLine.lineY(x));
            ctx.stroke();
        }
    }

    Repeater {
        model: rootResumeLine.notes

        // Zero-sized, at the knot: everything turns around it.
        Item {
            id: note

            required property var modelData
            required property int index

            readonly property bool current: index === rootResumeLine.selected
            readonly property color tone: rootResumeLine.toneColor(modelData.tone)
            readonly property bool coming: modelData.tone === "dim"
            readonly property real cord: 26 + (index % 2) * 12
            property real push: 0

            x: (index + 0.5) * rootResumeLine.slotWidth
            y: rootResumeLine.lineY(x)
            rotation: 0.7 * Math.sin(rootResumeLine.sway + index * 1.9) + push

            onCurrentChanged: {
                if (!current)
                    return;
                swing.stop();
                push = index % 2 === 0 ? 4 : -4;
                swing.start();
            }

            SpringAnimation {
                id: swing

                target: note
                property: "push"
                to: 0
                spring: 2.2
                damping: 0.09
                epsilon: 0.02
            }

            Rectangle {
                x: -width / 2
                width: 1.5
                height: note.cord
                antialiasing: true
                color: Qt.alpha(note.tone, 0.55)
            }

            // The knot, with a glow when the day is here or gone.
            Rectangle {
                anchors.centerIn: knot
                visible: !note.coming
                width: 24
                height: 24
                radius: 12
                color: Qt.alpha(note.tone, 0.2)
            }

            Rectangle {
                id: knot

                x: -5
                y: -5
                width: 10
                height: 10
                radius: 5
                color: note.coming ? rootResumeLine.rt.knotColor : note.tone
                border.width: 1.5
                border.color: note.tone
            }

            Rectangle {
                x: -width / 2
                y: note.cord
                width: rootResumeLine.noteWidth
                height: words.height + 26
                radius: 16
                antialiasing: true
                color: Qt.alpha(note.tone, note.coming ? 0.05 : note.current ? 0.24 : 0.15)
                border.width: 1
                border.color: note.current ? rootResumeLine.rt.selectedBorderColor : Qt.alpha(note.tone, note.coming ? 0.25 : 0.5)

                Behavior on color {
                    ColorAnimation {
                        duration: rootResumeLine.rt.selectDuration
                    }
                }

                Column {
                    id: words

                    x: 16
                    y: 13
                    width: parent.width - 32
                    spacing: 3

                    Text {
                        width: parent.width
                        text: note.modelData.where
                        elide: Text.ElideRight
                        color: note.tone
                        font.pixelSize: rootResumeLine.rt.metaPixelSize
                        font.weight: Font.DemiBold
                    }

                    Text {
                        width: parent.width
                        text: note.modelData.head
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        maximumLineCount: note.modelData.body.length > 0 ? 1 : 3
                        elide: Text.ElideRight
                        color: note.coming ? rootResumeLine.rt.dimColor : rootResumeLine.rt.textColor
                        font.pixelSize: rootResumeLine.rt.leadPixelSize
                    }

                    Text {
                        visible: text.length > 0
                        width: parent.width
                        text: note.modelData.body
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        color: rootResumeLine.rt.dimColor
                        font.pixelSize: rootResumeLine.rt.bodyPixelSize
                    }

                    // The file behind it: choosing the note asks what to open it with.
                    Row {
                        visible: note.modelData.file.length > 0
                        topPadding: 3
                        spacing: 7

                        Text {
                            id: sheet

                            text: "󰈙"
                            color: rootResumeLine.rt.accentColor
                            font.family: rootResumeLine.iconFont
                            font.pixelSize: rootResumeLine.rt.bodyPixelSize
                        }

                        Text {
                            width: words.width - sheet.width - 7
                            text: note.modelData.file
                            textFormat: Text.PlainText
                            elide: Text.ElideMiddle
                            color: rootResumeLine.rt.accentColor
                            font.pixelSize: rootResumeLine.rt.metaPixelSize
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: rootResumeLine.chosen(note.index)
                    onClicked: rootResumeLine.opened(note.index)
                }
            }
        }
    }
}
