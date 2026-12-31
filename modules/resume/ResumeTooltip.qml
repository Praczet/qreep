import QtQuick

// The pill's hover card: what is late or for today, else what comes next.
Column {
    id: rootResumeTooltip

    required property QtObject rt
    required property QtObject reminder

    readonly property var due: reminder.due
    readonly property var shown: (due.length > 0 ? due : reminder.coming.slice(0, 1)).slice(0, 5).map(item => wording.todo(item, new Date()))

    spacing: 12
    width: rt.tooltipWidth

    ResumeText {
        id: wording
    }

    Text {
        text: rootResumeTooltip.due.length > 0 ? wording.dueSummary(rootResumeTooltip.due) : "Nothing due today"
        color: rootResumeTooltip.rt.textColor
        font.pixelSize: rootResumeTooltip.rt.namePixelSize - 4
        font.weight: Font.Light
    }

    Text {
        visible: rootResumeTooltip.reminder.problem.length > 0
        width: parent.width
        text: rootResumeTooltip.reminder.problem
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        color: rootResumeTooltip.rt.errorColor
        font.pixelSize: rootResumeTooltip.rt.metaPixelSize
    }

    Repeater {
        model: rootResumeTooltip.shown

        Item {
            id: line

            required property var modelData

            readonly property color tone: modelData.tone === "error" ? rootResumeTooltip.rt.errorColor : modelData.tone === "waiting" ? rootResumeTooltip.rt.waitingColor : rootResumeTooltip.rt.dimColor

            width: rootResumeTooltip.width
            height: words.height

            Rectangle {
                y: 4
                width: 8
                height: 8
                radius: 4
                color: line.tone
            }

            Column {
                id: words

                x: 20
                width: parent.width - x
                spacing: 1

                Text {
                    width: parent.width
                    text: line.modelData.text
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: rootResumeTooltip.rt.textColor
                    font.pixelSize: rootResumeTooltip.rt.bodyPixelSize
                }

                Text {
                    text: line.modelData.where
                    color: line.tone
                    font.pixelSize: rootResumeTooltip.rt.metaPixelSize - 1
                }
            }
        }
    }

    Text {
        text: "Click: where was I?"
        color: rootResumeTooltip.rt.dimColor
        font.pixelSize: rootResumeTooltip.rt.metaPixelSize - 1
    }
}
