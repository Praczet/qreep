import QtQuick

// The do-not-disturb pill's hover card: how many popups were held back and from which
// apps, then who keeps it quiet and until when, and the click when there is one.
Column {
    id: rootDndTooltip

    required property QtObject nt
    required property QtObject service

    readonly property int held: service.dndHeldCount
    readonly property var holders: [
        { on: service.dndManual, label: "You", until: "until you turn it off" },
        { on: service.dndRecording, label: "Recording", until: "until it stops" },
        { on: service.dndFocus, label: "Focus", until: "until its countdown ends or pauses" }
    ].filter(holder => holder.on)

    spacing: 12
    width: nt.dndTooltipWidth

    Column {
        width: parent.width
        spacing: 3

        Row {
            spacing: 10

            Text {
                id: headline

                text: !rootDndTooltip.service.doNotDisturb ? "Off" : rootDndTooltip.held > 0 ? String(rootDndTooltip.held) : "Quiet"
                color: rootDndTooltip.service.doNotDisturb ? rootDndTooltip.nt.dndTextColor : rootDndTooltip.nt.dndTooltipDimColor
                font.pixelSize: rootDndTooltip.nt.dndTooltipNumberPixelSize
                font.weight: Font.Light
            }

            Text {
                anchors.baseline: headline.baseline
                visible: rootDndTooltip.held > 0
                text: rootDndTooltip.held === 1 ? "popup held back" : "popups held back"
                color: rootDndTooltip.nt.dndTooltipDimColor
                font.pixelSize: rootDndTooltip.nt.dndTooltipBodyPixelSize
            }
        }

        Text {
            width: parent.width
            text: !rootDndTooltip.service.doNotDisturb ? "popups show again" : rootDndTooltip.held > 0 ? rootDndTooltip.service.heldAppsText() : "nothing held back yet"
            textFormat: Text.PlainText
            color: rootDndTooltip.nt.dndTooltipDimColor
            font.pixelSize: rootDndTooltip.nt.dndTooltipBodyPixelSize
            wrapMode: Text.Wrap
        }
    }

    Column {
        visible: rootDndTooltip.holders.length > 0
        width: parent.width
        spacing: 7

        Repeater {
            model: rootDndTooltip.holders

            Item {
                id: holder

                required property var modelData

                width: rootDndTooltip.width
                height: holderLabel.implicitHeight

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 8
                    height: 8
                    radius: 4
                    color: rootDndTooltip.nt.dndIconColor
                }

                Text {
                    id: holderLabel

                    x: 18
                    text: holder.modelData.label
                    color: rootDndTooltip.nt.dndTextColor
                    font.pixelSize: rootDndTooltip.nt.dndTooltipBodyPixelSize
                }

                Text {
                    anchors.right: parent.right
                    anchors.baseline: holderLabel.baseline
                    text: holder.modelData.until
                    color: rootDndTooltip.nt.dndTooltipDimColor
                    font.pixelSize: rootDndTooltip.nt.dndTooltipSmallPixelSize + 1
                }
            }
        }
    }

    Text {
        visible: rootDndTooltip.service.doNotDisturb
        width: parent.width
        text: "Held popups wait in the notification center. Critical ones still pop."
        color: rootDndTooltip.nt.dndTooltipDimColor
        font.pixelSize: rootDndTooltip.nt.dndTooltipSmallPixelSize
        wrapMode: Text.Wrap
    }

    // The click only drops your own hold, so without one there is nothing to promise.
    Text {
        visible: rootDndTooltip.service.dndManual
        text: rootDndTooltip.holders.length > 1 ? "Click: drop your hold" : "Click: let popups show again"
        color: rootDndTooltip.nt.dndTooltipFaintColor
        font.pixelSize: rootDndTooltip.nt.dndTooltipSmallPixelSize
    }
}
