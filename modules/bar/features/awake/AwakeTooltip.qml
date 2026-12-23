import QtQuick

// The awake pill's hover card: the time left and a line that drains with it, or just
// "Awake" when the hold has no end. The holders are listed only when there are two;
// otherwise the line under the headline already says who.
Column {
    id: rootAwakeTooltip

    required property QtObject at
    required property QtObject controller

    readonly property bool timed: controller.manual && controller.manualUntil > 0
    readonly property bool shared: controller.manual && controller.recording

    spacing: 12
    width: at.tooltipWidth

    Column {
        width: parent.width
        spacing: 3

        Text {
            text: !rootAwakeTooltip.controller.active ? "Released" : rootAwakeTooltip.timed ? rootAwakeTooltip.controller.remainingText : "Awake"
            color: rootAwakeTooltip.controller.active ? rootAwakeTooltip.at.tooltipTextColor : rootAwakeTooltip.at.tooltipDimColor
            font.pixelSize: rootAwakeTooltip.at.tooltipNumberPixelSize
            font.weight: Font.Light
        }

        Text {
            width: parent.width
            text: rootAwakeTooltip.subline()
            color: rootAwakeTooltip.at.tooltipDimColor
            font.pixelSize: rootAwakeTooltip.at.tooltipBodyPixelSize
            wrapMode: Text.Wrap
        }
    }

    Rectangle {
        visible: rootAwakeTooltip.timed
        width: parent.width
        height: 6
        radius: 3
        color: rootAwakeTooltip.at.tooltipTrackColor

        Rectangle {
            width: parent.width * rootAwakeTooltip.controller.remainingFraction
            height: parent.height
            radius: 3
            color: rootAwakeTooltip.at.iconColor
        }
    }

    Column {
        visible: rootAwakeTooltip.shared
        width: parent.width
        spacing: 7

        Repeater {
            model: [
                { "label": "You", "until": rootAwakeTooltip.timed ? "until " + rootAwakeTooltip.endTime() : "until turned off" },
                { "label": "Recording", "until": "until it stops" }
            ]

            Item {
                id: holder

                required property var modelData

                width: rootAwakeTooltip.width
                height: holderLabel.implicitHeight

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 8
                    height: 8
                    radius: 4
                    color: rootAwakeTooltip.at.iconColor
                }

                Text {
                    id: holderLabel

                    x: 18
                    text: holder.modelData.label
                    color: rootAwakeTooltip.at.tooltipTextColor
                    font.pixelSize: rootAwakeTooltip.at.tooltipBodyPixelSize
                }

                Text {
                    anchors.right: parent.right
                    anchors.baseline: holderLabel.baseline
                    text: holder.modelData.until
                    color: rootAwakeTooltip.at.tooltipDimColor
                    font.pixelSize: rootAwakeTooltip.at.tooltipSmallPixelSize + 1
                }
            }
        }
    }

    // A recording's hold has no click, so there is nothing to promise.
    Text {
        visible: rootAwakeTooltip.controller.manual
        text: rootAwakeTooltip.shared ? "Click: drop your hold" : "Click: let it sleep again"
        color: rootAwakeTooltip.at.tooltipFaintColor
        font.pixelSize: rootAwakeTooltip.at.tooltipSmallPixelSize
    }

    function endTime() {
        return Qt.formatTime(new Date(controller.manualUntil), "HH:mm");
    }

    function subline() {
        if (!controller.active)
            return "the screen may sleep again";
        if (shared)
            return "two things keep the screen on";
        if (controller.recording)
            return "until the recording stops";
        return timed ? "you keep the screen on until " + endTime() : "you keep the screen on until you turn it off";
    }
}
