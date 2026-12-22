import QtQuick

// One event line in the clock card: a dot in the event's colour, when, and what.
// `lit` marks the one happening now.
Item {
    id: rootClockTooltipEvent

    required property QtObject ct
    property string when
    property string title
    property color dot: ct.tooltipEventColor
    property bool lit: false

    height: 18

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 7
        height: 7
        radius: 3.5
        color: rootClockTooltipEvent.dot
    }

    Text {
        id: whenText

        x: 15
        anchors.verticalCenter: parent.verticalCenter
        width: rootClockTooltipEvent.ct.tooltipWhenWidth
        text: rootClockTooltipEvent.when
        color: rootClockTooltipEvent.lit ? rootClockTooltipEvent.ct.tooltipAccentColor : rootClockTooltipEvent.ct.tooltipDimColor
        font.pixelSize: rootClockTooltipEvent.ct.tooltipSmallPixelSize + 1
        font.features: { "tnum": 1 }
        elide: Text.ElideRight
    }

    Text {
        anchors.left: whenText.right
        anchors.leftMargin: 8
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: rootClockTooltipEvent.title
        textFormat: Text.PlainText
        color: rootClockTooltipEvent.lit ? rootClockTooltipEvent.ct.tooltipTextColor : rootClockTooltipEvent.ct.tooltipDimColor
        font.pixelSize: rootClockTooltipEvent.ct.tooltipBodyPixelSize
        font.weight: rootClockTooltipEvent.lit ? Font.DemiBold : Font.Normal
        elide: Text.ElideRight
    }
}
