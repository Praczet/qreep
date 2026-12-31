import QtQuick

// One project on the "Where was I?" page: a dot on its top edge for the thread, the name, the
// branch and when, the next thing to do in larger type, then the rest of the story.
// The dot breathes amber while a Claude session waits for you.
// No Quickshell imports, so it can be drawn offscreen.
Rectangle {
    id: rootResumeCard

    required property QtObject rt
    required property var project
    // [{ icon, text, tone }] from ResumeText.lines(), the next thing first.
    property var lines: []
    property string when: ""
    property string iconFont: ""
    property bool selected: false

    readonly property bool waiting: lines.some(line => line.tone === "waiting")
    // On the top edge, so the thread strings the cards together instead of running
    // behind their text.
    readonly property real dotY: 0
    readonly property color dotColor: waiting ? rt.waitingColor : rt.accentColor

    signal chosen
    signal opened

    radius: rt.radius
    // Glass: a breath of light from above, clearer towards the bottom.
    gradient: Gradient {
        GradientStop {
            position: 0
            color: rootResumeCard.rt.glassTopColor
        }

        GradientStop {
            position: 1
            color: rootResumeCard.rt.glassBottomColor
        }
    }
    border.width: 1
    border.color: selected ? rt.selectedBorderColor : rt.borderColor

    Behavior on border.color {
        ColorAnimation {
            duration: rootResumeCard.rt.selectDuration
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: rootResumeCard.chosen()
        onClicked: rootResumeCard.opened()
    }

    // The dot on the thread.
    Rectangle {
        id: glow

        x: rootResumeCard.rt.cardPadding - width / 2 + 5
        y: rootResumeCard.dotY - height / 2
        width: 26
        height: 26
        radius: 13
        color: rootResumeCard.dotColor
        opacity: 0.18

        SequentialAnimation on scale {
            running: rootResumeCard.waiting && rootResumeCard.visible
            loops: Animation.Infinite

            NumberAnimation {
                from: 0.7
                to: 1.3
                duration: 1100
                easing.type: Easing.InOutSine
            }

            NumberAnimation {
                from: 1.3
                to: 0.7
                duration: 1100
                easing.type: Easing.InOutSine
            }
        }
    }

    Rectangle {
        anchors.centerIn: glow
        width: 10
        height: 10
        radius: 5
        color: rootResumeCard.dotColor
    }

    Column {
        x: rootResumeCard.rt.cardPadding
        y: rootResumeCard.rt.cardPadding
        width: parent.width - rootResumeCard.rt.cardPadding * 2
        spacing: 6

        Text {
            width: parent.width
            text: rootResumeCard.project.name
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: rootResumeCard.selected ? rootResumeCard.rt.accentColor : rootResumeCard.rt.textColor
            font.pixelSize: rootResumeCard.rt.namePixelSize
            font.weight: Font.Light
        }

        Text {
            width: parent.width
            text: rootResumeCard.when
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: rootResumeCard.rt.dimColor
            font.pixelSize: rootResumeCard.rt.metaPixelSize
        }

        Item {
            width: 1
            height: 10
        }

        // The next thing, in larger type.
        Text {
            visible: rootResumeCard.lines.length > 0
            width: parent.width
            text: rootResumeCard.lines.length > 0 ? rootResumeCard.lines[0].text : ""
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            maximumLineCount: 3
            elide: Text.ElideRight
            color: rootResumeCard.toneColor(rootResumeCard.lines.length > 0 ? rootResumeCard.lines[0].tone : "", true)
            font.pixelSize: rootResumeCard.rt.leadPixelSize
            lineHeight: 1.15
        }

        Item {
            width: 1
            height: 6
        }

        Repeater {
            model: rootResumeCard.lines.slice(1, 5)

            Row {
                id: line

                required property var modelData

                spacing: 8

                Text {
                    width: 18
                    text: line.modelData.icon
                    color: rootResumeCard.toneColor(line.modelData.tone, false)
                    font.family: rootResumeCard.iconFont
                    font.pixelSize: rootResumeCard.rt.bodyPixelSize
                }

                Text {
                    width: rootResumeCard.width - rootResumeCard.rt.cardPadding * 2 - 26
                    text: line.modelData.text
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: rootResumeCard.toneColor(line.modelData.tone, false)
                    font.pixelSize: rootResumeCard.rt.bodyPixelSize
                }
            }
        }
    }

    function toneColor(tone, lead) {
        if (tone === "waiting")
            return rt.waitingColor;
        if (tone === "error")
            return rt.errorColor;
        if (tone === "dim")
            return lead ? rt.textColor : rt.dimColor;
        return rt.textColor;
    }
}
