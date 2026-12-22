import QtQuick
import "../resume" as ResumeModule

// The doctor pill's hover card: how many things need you, then each one with its
// level, how long it has been noticed, what it means, and the command that looks
// closer. The worst comes first, as the doctor sorts them.
Column {
    id: rootDoctorTooltip

    required property QtObject dt
    required property QtObject controller

    readonly property var problems: controller.problems
    readonly property var shown: problems.slice(0, dt.tooltipShown)

    spacing: 12
    width: dt.tooltipWidth

    ResumeModule.ResumeText {
        id: wording
    }

    Column {
        width: parent.width
        spacing: 2

        Text {
            text: rootDoctorTooltip.problems.length === 1 ? "One thing needs you" : rootDoctorTooltip.problems.length + " things need you"
            color: rootDoctorTooltip.dt.levelColor(rootDoctorTooltip.controller.level)
            font.pixelSize: rootDoctorTooltip.dt.tooltipNumberPixelSize
            font.weight: Font.Light
        }

        Text {
            visible: rootDoctorTooltip.controller.checkedAt > 0
            text: "checked " + wording.ago(Date.now() / 1000 - rootDoctorTooltip.controller.checkedAt)
            color: rootDoctorTooltip.dt.tooltipFaintColor
            font.pixelSize: rootDoctorTooltip.dt.tooltipSmallPixelSize
        }
    }

    Repeater {
        model: rootDoctorTooltip.shown

        Item {
            id: problem

            required property var modelData

            width: rootDoctorTooltip.width
            height: problemText.implicitHeight

            // The level, as a bar down the side: red for urgent, amber for a warning.
            Rectangle {
                width: 3
                height: parent.height
                radius: 1.5
                color: rootDoctorTooltip.dt.levelColor(problem.modelData.level)
            }

            Column {
                id: problemText

                x: 13
                width: parent.width - x
                spacing: 3

                Item {
                    width: parent.width
                    height: title.implicitHeight

                    Text {
                        id: title

                        width: Math.min(implicitWidth, parent.width - since.implicitWidth - 12)
                        text: problem.modelData.title
                        textFormat: Text.PlainText
                        color: rootDoctorTooltip.dt.textColor
                        font.pixelSize: rootDoctorTooltip.dt.tooltipBodyPixelSize
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    Text {
                        id: since

                        anchors.right: parent.right
                        anchors.baseline: title.baseline
                        visible: problem.modelData.since > 0 && rootDoctorTooltip.controller.checkedAt > 0
                        text: "noticed " + wording.ago(rootDoctorTooltip.controller.checkedAt - problem.modelData.since)
                        color: rootDoctorTooltip.dt.tooltipFaintColor
                        font.pixelSize: rootDoctorTooltip.dt.tooltipSmallPixelSize
                    }
                }

                Text {
                    width: parent.width
                    visible: text.length > 0
                    text: problem.modelData.detail || ""
                    textFormat: Text.PlainText
                    color: rootDoctorTooltip.dt.dimColor
                    font.pixelSize: rootDoctorTooltip.dt.tooltipSmallPixelSize + 1
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    visible: text.length > 0
                    text: problem.modelData.command || ""
                    textFormat: Text.PlainText
                    color: rootDoctorTooltip.dt.tooltipFaintColor
                    font.pixelSize: rootDoctorTooltip.dt.tooltipSmallPixelSize
                    font.family: "monospace"
                    elide: Text.ElideRight
                }
            }
        }
    }

    Text {
        visible: rootDoctorTooltip.problems.length > rootDoctorTooltip.shown.length
        text: "and " + (rootDoctorTooltip.problems.length - rootDoctorTooltip.shown.length) + " more on the card"
        color: rootDoctorTooltip.dt.dimColor
        font.pixelSize: rootDoctorTooltip.dt.tooltipSmallPixelSize + 1
    }

    Text {
        text: "Click: what to do" + (rootDoctorTooltip.controller.putOff > 0 ? "   ·   " + rootDoctorTooltip.controller.putOff + " put off for later" : "")
        color: rootDoctorTooltip.dt.tooltipFaintColor
        font.pixelSize: rootDoctorTooltip.dt.tooltipSmallPixelSize
    }
}
