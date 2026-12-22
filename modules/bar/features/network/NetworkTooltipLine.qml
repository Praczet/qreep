import QtQuick

// One line of the network card: an icon, what it is, and how it is. `bars` (0-100)
// draws the Wi-Fi signal as four rising bars; -1 leaves them out.
Item {
    id: rootNetworkTooltipLine

    required property QtObject nt
    required property string iconFont
    property string icon
    property bool active: false
    property string label
    property string value
    property int bars: -1

    width: parent ? parent.width : nt.tooltipWidth
    height: 20

    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: rootNetworkTooltipLine.nt.tooltipIconColumn
        text: rootNetworkTooltipLine.icon
        color: rootNetworkTooltipLine.active ? rootNetworkTooltipLine.nt.tooltipAccentColor : rootNetworkTooltipLine.nt.tooltipFaintColor
        font.family: rootNetworkTooltipLine.iconFont
        font.pixelSize: 16
    }

    Text {
        x: rootNetworkTooltipLine.nt.tooltipIconColumn
        anchors.verticalCenter: parent.verticalCenter
        text: rootNetworkTooltipLine.label
        color: rootNetworkTooltipLine.active ? rootNetworkTooltipLine.nt.tooltipTextColor : rootNetworkTooltipLine.nt.tooltipDimColor
        font.pixelSize: rootNetworkTooltipLine.nt.tooltipBodyPixelSize
    }

    Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, rootNetworkTooltipLine.width * 0.55)
            text: rootNetworkTooltipLine.value
            textFormat: Text.PlainText
            color: rootNetworkTooltipLine.active ? rootNetworkTooltipLine.nt.tooltipDimColor : rootNetworkTooltipLine.nt.tooltipFaintColor
            font.pixelSize: rootNetworkTooltipLine.nt.tooltipSmallPixelSize + 1
            elide: Text.ElideRight
        }

        Row {
            anchors.bottom: parent.verticalCenter
            anchors.bottomMargin: -6
            visible: rootNetworkTooltipLine.bars >= 0
            spacing: 2

            Repeater {
                model: 4

                Rectangle {
                    required property int index

                    anchors.bottom: parent.bottom
                    width: 3
                    height: 4 + index * 3
                    radius: 1
                    // Lit up to the signal: 25% per bar, the first from any signal at all.
                    color: rootNetworkTooltipLine.bars > index * 25 ? rootNetworkTooltipLine.nt.tooltipAccentColor : rootNetworkTooltipLine.nt.tooltipTrackColor
                }
            }
        }
    }
}
