import QtQuick

// The timer pill's hover card: the time, what it is for and when it ends, a line that
// fills like the pie, then the three clicks.
Column {
    id: rootTimerTooltip

    required property QtObject tt
    required property QtObject service

    spacing: 12
    width: tt.tooltipWidth

    Column {
        width: parent.width
        spacing: 3

        Text {
            text: rootTimerTooltip.service.done ? "Time's up" : rootTimerTooltip.service.displayText
            color: rootTimerTooltip.service.done ? rootTimerTooltip.tt.doneColor : rootTimerTooltip.service.running ? rootTimerTooltip.tt.textColor : rootTimerTooltip.tt.dimColor
            font.pixelSize: rootTimerTooltip.tt.tooltipNumberPixelSize
            font.weight: Font.Light
            font.features: ({ "tnum": 1 })
        }

        Text {
            width: parent.width
            text: rootTimerTooltip.service.labelText + rootTimerTooltip.when()
            textFormat: Text.PlainText
            color: rootTimerTooltip.tt.dimColor
            font.pixelSize: rootTimerTooltip.tt.tooltipBodyPixelSize
            wrapMode: Text.Wrap
        }
    }

    Rectangle {
        visible: rootTimerTooltip.service.isCountdown
        width: parent.width
        height: 6
        radius: 3
        color: rootTimerTooltip.tt.trackColor

        Rectangle {
            width: parent.width * rootTimerTooltip.service.progress
            height: parent.height
            radius: 3
            color: rootTimerTooltip.service.done ? rootTimerTooltip.tt.doneColor : rootTimerTooltip.tt.accentColor
        }
    }

    Text {
        text: "Click: open  ·  Middle: " + (rootTimerTooltip.service.done ? "again" : rootTimerTooltip.service.running ? "pause" : "resume") + "  ·  Right: stop"
        color: rootTimerTooltip.tt.faintColor
        font.pixelSize: rootTimerTooltip.tt.tooltipSmallPixelSize
    }

    function when() {
        if (service.done)
            return "";
        if (!service.running)
            return "  ·  paused";
        return service.isCountdown ? "  ·  ends at " + Qt.formatTime(new Date(service.targetAt), "HH:mm") : "";
    }
}
