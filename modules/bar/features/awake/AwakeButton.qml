import QtQuick
import "../../../../components" as Components

// A cup while something keeps the screen awake, nothing otherwise. Left click
// drops your own hold; a recording's hold ends with the recording.
Components.QreepModule {
    id: rootAwakeButton

    required property QtObject controller

    readonly property QtObject at: theme.modules.awake

    tooltipTitle: "Staying awake"
    tooltipContent: tooltipText()

    // Shown instead of the text above when the bar passes it on.
    readonly property Component tooltipBody: AwakeTooltip {
        at: rootAwakeButton.at
        controller: rootAwakeButton.controller
    }

    color: hovered ? theme.modules.bar.pill.hoverBackgroundColor : theme.modules.bar.pill.backgroundColor
    border.width: 0
    border.color: at.iconColor

    Connections {
        target: rootAwakeButton.controller

        function onAcknowledged() {
            rootAwakeButton.border.width = 1;
            ackTimer.restart();
        }
    }

    Timer {
        id: ackTimer

        interval: rootAwakeButton.at.ackDuration
        repeat: false
        onTriggered: rootAwakeButton.border.width = 0
    }

    function tooltipText() {
        const lines = [];

        if (controller.manual)
            lines.push(controller.manualUntil > 0 ? "You, until " + Qt.formatTime(new Date(controller.manualUntil), "HH:mm") + " (" + controller.remainingText + " left)" : "You, until turned off");
        if (controller.recording)
            lines.push("A recording, until it stops");
        lines.push(controller.manual ? "Left click: let it sleep again" : "Ends with the recording");
        return lines.join("\n");
    }

    Row {
        spacing: rootAwakeButton.at.contentSpacing

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: rootAwakeButton.at.icon
            color: rootAwakeButton.at.iconColor
            font.family: rootAwakeButton.theme.iconFontFamily
            font.pixelSize: rootAwakeButton.at.iconPixelSize
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: text.length > 0
            text: rootAwakeButton.controller.remainingText
            color: rootAwakeButton.at.textColor
            font.pixelSize: rootAwakeButton.at.textPixelSize
            font.bold: true
        }
    }
}
