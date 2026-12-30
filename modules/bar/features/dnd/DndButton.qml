import QtQuick
import "../../../../components" as Components

// A muted bell while do-not-disturb is on, with how many popups it has held
// back. Left click turns your own quiet off; a recording's or focus's quiet ends with it.
Components.QreepModule {
    id: rootDndButton

    required property QtObject service

    readonly property QtObject nt: theme.modules.notification

    tooltipTitle: "Do not disturb"
    tooltipContent: tooltipText()

    // Shown instead of the text above when the bar passes it on.
    readonly property Component tooltipBody: DndTooltip {
        nt: rootDndButton.nt
        service: rootDndButton.service
    }

    color: hovered ? theme.modules.bar.pill.hoverBackgroundColor : theme.modules.bar.pill.backgroundColor
    border.width: 0
    border.color: nt.dndIconColor

    Connections {
        target: rootDndButton.service

        function onDndAcknowledged() {
            rootDndButton.border.width = 1;
            ackTimer.restart();
        }
    }

    Timer {
        id: ackTimer

        interval: rootDndButton.nt.dndAckDuration
        repeat: false
        onTriggered: rootDndButton.border.width = 0
    }

    function tooltipText() {
        const lines = [];

        if (service.dndManual)
            lines.push("You turned it on");
        if (service.dndRecording)
            lines.push("A recording, until it stops");
        if (service.dndFocus)
            lines.push("Focus, until its countdown ends or pauses");
        lines.push(service.dndHeldCount === 1 ? "1 popup held back" : service.dndHeldCount + " popups held back");
        lines.push("They are in the notification center. Critical ones still pop.");
        lines.push(service.dndManual ? "Left click: turn yours off" : "Ends by itself");
        return lines.join("\n");
    }

    Row {
        spacing: rootDndButton.nt.dndContentSpacing

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: rootDndButton.nt.dndIcon
            color: rootDndButton.nt.dndIconColor
            font.family: rootDndButton.theme.iconFontFamily
            font.pixelSize: rootDndButton.nt.dndIconPixelSize
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: rootDndButton.service.dndHeldCount > 0
            text: String(rootDndButton.service.dndHeldCount)
            color: rootDndButton.nt.dndTextColor
            font.pixelSize: rootDndButton.nt.dndTextPixelSize
            font.bold: true
        }
    }
}
