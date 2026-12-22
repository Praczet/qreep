import QtQuick

// The pill's tooltip: how full, a capsule that fills (and shimmers while charging),
// when it will be full or empty as a time of day, and what it draws.
Column {
    id: rootBatteryTooltip

    required property QtObject bt
    required property QtObject service

    readonly property var device: service.device
    readonly property color tone: !service.available ? bt.unavailableColor : service.isCritical ? bt.criticalColor : service.isLow ? bt.lowColor : service.charging ? bt.accentColor : bt.goodColor

    spacing: 10
    topPadding: 2
    bottomPadding: 2

    Row {
        spacing: 12

        Text {
            text: rootBatteryTooltip.service.available ? rootBatteryTooltip.service.percent + "%" : "?"
            color: rootBatteryTooltip.tone
            font.pixelSize: rootBatteryTooltip.bt.tooltipNumberPixelSize
            font.weight: Font.Light
        }

        Text {
            anchors.baseline: parent.children[0].baseline
            text: rootBatteryTooltip.stateText()
            color: rootBatteryTooltip.bt.dimColor
            font.pixelSize: rootBatteryTooltip.bt.tooltipBodyPixelSize
        }
    }

    // The capsule. A faint mark at the low line; a light that runs along while charging.
    Rectangle {
        id: capsule

        width: rootBatteryTooltip.bt.tooltipCapsuleWidth
        height: rootBatteryTooltip.bt.tooltipCapsuleHeight
        radius: height / 2
        color: rootBatteryTooltip.bt.faintColor
        clip: true

        Rectangle {
            id: fill

            width: Math.max(capsule.height, capsule.width * rootBatteryTooltip.service.percent / 100)
            height: parent.height
            radius: parent.radius
            color: rootBatteryTooltip.tone
            clip: true

            Behavior on width {
                NumberAnimation {
                    duration: 400
                    easing.type: Easing.OutCubic
                }
            }

            Rectangle {
                id: shimmer

                visible: rootBatteryTooltip.service.charging
                width: 46
                height: parent.height
                gradient: Gradient {
                    orientation: Gradient.Horizontal

                    GradientStop {
                        position: 0
                        color: "transparent"
                    }

                    GradientStop {
                        position: 0.5
                        color: Qt.rgba(1, 1, 1, 0.45)
                    }

                    GradientStop {
                        position: 1
                        color: "transparent"
                    }
                }

                NumberAnimation on x {
                    running: shimmer.visible
                    loops: Animation.Infinite
                    from: -shimmer.width
                    to: fill.width
                    duration: 1600
                    easing.type: Easing.InOutSine
                }
            }
        }

        Rectangle {
            x: capsule.width * 0.2
            width: 1.5
            height: parent.height
            color: rootBatteryTooltip.bt.dimColor
            opacity: 0.6
        }
    }

    Text {
        text: rootBatteryTooltip.timeText()
        color: rootBatteryTooltip.bt.textColor
        font.pixelSize: rootBatteryTooltip.bt.tooltipBodyPixelSize
    }

    Text {
        visible: text.length > 0
        text: rootBatteryTooltip.factsText()
        color: rootBatteryTooltip.bt.dimColor
        font.pixelSize: rootBatteryTooltip.bt.tooltipSmallPixelSize
    }

    function stateText() {
        if (!service.available)
            return "no battery reading";
        if (service.charging)
            return "charging";
        if (service.fullyCharged)
            return "full, on power";
        return service.onBattery ? "on battery" : "on power, not charging";
    }

    // A time of day is easier to plan with than a duration; the duration comes second.
    function timeText() {
        if (!service.available)
            return "UPower has no battery to report.";
        if (service.fullyCharged)
            return "Nothing to wait for.";
        const seconds = service.timeRemaining;

        if (!(seconds > 0))
            return service.onBattery || service.charging ? "Working out how long…" : "Holding steady while plugged in.";
        const at = Qt.formatTime(new Date(Date.now() + seconds * 1000), "HH:mm");
        const span = service.formatTime(seconds);

        return service.charging ? "Full at " + at + "  ·  in " + span : "Lasts until about " + at + "  ·  " + span + " left";
    }

    function factsText() {
        const parts = [];
        const rate = Math.abs(Number(service.changeRate) || 0);

        if (rate > 0.05)
            parts.push((service.charging ? "taking in " : "drawing ") + rate.toFixed(1) + " W");
        if (device && device.healthSupported && device.healthPercentage > 0)
            parts.push("health " + Math.round(device.healthPercentage) + "%");
        return parts.join("  ·  ");
    }
}
