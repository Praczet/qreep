import QtQuick

// The volume pill's hover card: the output level large, a bar up to the most the
// service allows with a mark at 100%, the output's name, then the microphone the
// same way, smaller. Muted reads amber, not silent grey: it is a choice to undo.
Column {
    id: rootVolumeTooltip

    required property QtObject vt
    required property QtObject service

    spacing: 12
    width: vt.tooltipWidth

    // --- the output -----------------------------------------------------------------------
    Column {
        width: parent.width
        spacing: 6

        Row {
            spacing: 10

            Text {
                id: volumeNumber

                text: rootVolumeTooltip.service.sinkAvailable ? rootVolumeTooltip.service.sinkPercent + "%" : "No output"
                color: rootVolumeTooltip.service.sinkMuted ? rootVolumeTooltip.vt.tooltipDimColor : rootVolumeTooltip.vt.tooltipTextColor
                font.pixelSize: rootVolumeTooltip.vt.tooltipNumberPixelSize
                font.weight: Font.Light
                font.strikeout: rootVolumeTooltip.service.sinkMuted
            }

            Text {
                anchors.baseline: volumeNumber.baseline
                visible: rootVolumeTooltip.service.sinkMuted
                text: "muted"
                color: rootVolumeTooltip.vt.tooltipMutedColor
                font.pixelSize: rootVolumeTooltip.vt.tooltipBodyPixelSize
            }
        }

        VolumeTooltipBar {
            vt: rootVolumeTooltip.vt
            width: parent.width
            height: 8
            level: rootVolumeTooltip.service.sinkVolume
            most: rootVolumeTooltip.service.maxVolume
            muted: rootVolumeTooltip.service.sinkMuted
        }

        // The output's name gives way before the count of the others does.
        Item {
            width: parent.width
            height: sinkName.implicitHeight

            Text {
                id: sinkName

                width: Math.min(implicitWidth, parent.width - others.implicitWidth - (others.text.length > 0 ? 12 : 0))
                text: rootVolumeTooltip.service.sinkAvailable ? rootVolumeTooltip.service.sinkName : "PipeWire reports no output"
                textFormat: Text.PlainText
                color: rootVolumeTooltip.vt.tooltipDimColor
                font.pixelSize: rootVolumeTooltip.vt.tooltipBodyPixelSize
                elide: Text.ElideRight
            }

            Text {
                id: others

                anchors.right: parent.right
                anchors.baseline: sinkName.baseline
                text: rootVolumeTooltip.otherCount(rootVolumeTooltip.service.outputs)
                color: rootVolumeTooltip.vt.tooltipFaintColor
                font.pixelSize: rootVolumeTooltip.vt.tooltipSmallPixelSize
            }
        }
    }

    // --- the microphone -------------------------------------------------------------------
    Column {
        visible: rootVolumeTooltip.service.sourceAvailable
        width: parent.width
        spacing: 6

        Item {
            width: parent.width
            height: micName.implicitHeight

            Text {
                id: micName

                width: parent.width - micLevel.implicitWidth - 12
                text: "Microphone  ·  " + rootVolumeTooltip.service.sourceName
                textFormat: Text.PlainText
                color: rootVolumeTooltip.vt.tooltipDimColor
                font.pixelSize: rootVolumeTooltip.vt.tooltipSmallPixelSize + 1
                elide: Text.ElideRight
            }

            Text {
                id: micLevel

                anchors.right: parent.right
                text: rootVolumeTooltip.service.sourceMuted ? "muted" : rootVolumeTooltip.service.sourcePercent + "%"
                color: rootVolumeTooltip.service.sourceMuted ? rootVolumeTooltip.vt.tooltipMutedColor : rootVolumeTooltip.vt.tooltipTextColor
                font.pixelSize: rootVolumeTooltip.vt.tooltipSmallPixelSize + 1
            }
        }

        VolumeTooltipBar {
            vt: rootVolumeTooltip.vt
            width: parent.width
            height: 4
            level: rootVolumeTooltip.service.sourceVolume
            most: rootVolumeTooltip.service.maxVolume
            muted: rootVolumeTooltip.service.sourceMuted
        }
    }

    Text {
        text: "Click: mute  ·  Scroll: level  ·  Right-click: devices"
        color: rootVolumeTooltip.vt.tooltipFaintColor
        font.pixelSize: rootVolumeTooltip.vt.tooltipSmallPixelSize
    }

    function otherCount(list) {
        const others = (list ? list.length : 0) - 1;

        return others > 0 ? "+" + others + (others === 1 ? " other" : " others") : "";
    }
}
