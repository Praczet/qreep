import QtQuick

// The recording pill's hover card: the elapsed time, what is recorded and with which
// sound, where the file goes, then the two clicks.
Column {
    id: rootRecordTooltip

    required property QtObject rt
    required property QtObject service

    spacing: 12
    width: rt.tooltipWidth

    Column {
        width: parent.width
        spacing: 3

        Text {
            text: rootRecordTooltip.service.recording ? rootRecordTooltip.service.displayText : "Stopped"
            color: rootRecordTooltip.service.recording ? rootRecordTooltip.rt.tooltipTextColor : rootRecordTooltip.rt.tooltipDimColor
            font.pixelSize: rootRecordTooltip.rt.tooltipNumberPixelSize
            font.weight: Font.Light
            font.features: ({ "tnum": 1 })
        }

        Text {
            width: parent.width
            text: (rootRecordTooltip.service.mode === "output" ? "Whole output" : "Region") + ", " + rootRecordTooltip.service.audioChoices.choice(rootRecordTooltip.service.audio).said
            color: rootRecordTooltip.rt.tooltipDimColor
            font.pixelSize: rootRecordTooltip.rt.tooltipBodyPixelSize
            wrapMode: Text.Wrap
        }
    }

    Text {
        visible: text.length > 0
        width: parent.width
        text: rootRecordTooltip.service.filePath.replace(/^\/home\/[^\/]+/, "~")
        textFormat: Text.PlainText
        color: rootRecordTooltip.rt.tooltipDimColor
        font.pixelSize: rootRecordTooltip.rt.tooltipSmallPixelSize
        elide: Text.ElideMiddle
    }

    Text {
        visible: rootRecordTooltip.service.recording
        text: "Click: stop and save  ·  Right: discard"
        color: rootRecordTooltip.rt.tooltipFaintColor
        font.pixelSize: rootRecordTooltip.rt.tooltipSmallPixelSize
    }
}
