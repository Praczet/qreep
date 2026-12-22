import QtQuick

// The wayvibes pill's hover card: whether keys click, the sound profile, then the
// keyboard and the mouse each with its state and volume. Bound to the service, so a
// click under the pointer shows the new state in place.
Column {
    id: rootWayvibesTooltip

    required property QtObject wt
    required property QtObject service

    readonly property bool failed: service.error.length > 0

    spacing: 12
    width: wt.tooltipWidth

    Column {
        width: parent.width
        spacing: 3

        Text {
            text: rootWayvibesTooltip.service.busy ? (rootWayvibesTooltip.service.pendingAction === "start" ? "Starting…" : "Stopping…") : rootWayvibesTooltip.service.running ? "Clicking" : "Silent"
            color: rootWayvibesTooltip.service.running && !rootWayvibesTooltip.service.busy ? rootWayvibesTooltip.wt.tooltipTextColor : rootWayvibesTooltip.wt.tooltipDimColor
            font.pixelSize: rootWayvibesTooltip.wt.tooltipNumberPixelSize
            font.weight: Font.Light
        }

        Text {
            width: parent.width
            text: rootWayvibesTooltip.service.profile === "none" ? "no sound profile" : "the " + rootWayvibesTooltip.service.profile + " sounds"
            textFormat: Text.PlainText
            color: rootWayvibesTooltip.wt.tooltipDimColor
            font.pixelSize: rootWayvibesTooltip.wt.tooltipBodyPixelSize
            elide: Text.ElideRight
        }
    }

    Column {
        width: parent.width
        spacing: 9

        Repeater {
            model: [
                { "label": "Keyboard", "on": rootWayvibesTooltip.service.keyboardRunning, "volume": rootWayvibesTooltip.service.keyboardVolume, "detail": rootWayvibesTooltip.service.keyboardDevice.length > 0 ? rootWayvibesTooltip.service.keyboardDevice : "no device found" },
                { "label": "Mouse", "on": rootWayvibesTooltip.service.mouseRunning, "volume": rootWayvibesTooltip.service.mouseVolume, "detail": "" }
            ]

            Column {
                id: part

                required property var modelData

                width: rootWayvibesTooltip.width
                spacing: 5

                Item {
                    width: parent.width
                    height: partLabel.implicitHeight

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 8
                        height: 8
                        radius: 4
                        color: part.modelData.on ? rootWayvibesTooltip.wt.onColor : "transparent"
                        border.width: 1.5
                        border.color: part.modelData.on ? rootWayvibesTooltip.wt.onColor : rootWayvibesTooltip.wt.tooltipFaintColor
                    }

                    Text {
                        id: partLabel

                        x: 18
                        text: part.modelData.label + (part.modelData.detail.length > 0 ? "  ·  " + part.modelData.detail : "")
                        textFormat: Text.PlainText
                        color: part.modelData.on ? rootWayvibesTooltip.wt.tooltipTextColor : rootWayvibesTooltip.wt.tooltipDimColor
                        font.pixelSize: rootWayvibesTooltip.wt.tooltipBodyPixelSize
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.baseline: partLabel.baseline
                        text: part.modelData.on ? part.modelData.volume + "%" : "off"
                        color: part.modelData.on ? rootWayvibesTooltip.wt.tooltipDimColor : rootWayvibesTooltip.wt.tooltipFaintColor
                        font.pixelSize: rootWayvibesTooltip.wt.tooltipSmallPixelSize + 1
                    }
                }

                Rectangle {
                    x: 18
                    width: parent.width - x
                    height: 4
                    radius: 2
                    color: rootWayvibesTooltip.wt.tooltipTrackColor
                    opacity: part.modelData.on ? 1 : 0.5

                    Rectangle {
                        width: parent.width * Math.max(0, Math.min(100, part.modelData.volume)) / 100
                        height: parent.height
                        radius: 2
                        color: part.modelData.on ? rootWayvibesTooltip.wt.onColor : rootWayvibesTooltip.wt.tooltipFaintColor
                    }
                }
            }
        }
    }

    Text {
        width: parent.width
        visible: rootWayvibesTooltip.failed
        text: rootWayvibesTooltip.service.error
        textFormat: Text.PlainText
        color: rootWayvibesTooltip.wt.errorColor
        font.pixelSize: rootWayvibesTooltip.wt.tooltipSmallPixelSize + 1
        wrapMode: Text.Wrap
    }

    Text {
        text: "Click: turn clicking " + (rootWayvibesTooltip.service.running ? "off" : "on") + "  ·  Right-click: volume"
        color: rootWayvibesTooltip.wt.tooltipFaintColor
        font.pixelSize: rootWayvibesTooltip.wt.tooltipSmallPixelSize
    }
}
