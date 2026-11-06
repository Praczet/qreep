import QtQuick
import "../../../../components" as Components

// A moon that warms with the screen, and the temperature, or a dim moon and
// "off". Shown while hyprsunset answers, so turning it off never loses the
// way back. Two gestures only, and the tooltip says both, because a pill
// whose clicks you have to remember is a pill you stop clicking.
Components.QreepModule {
    id: rootNightLightButton

    required property QtObject controller

    readonly property QtObject nt: theme.modules.nightlight

    tooltipTitle: "Night light"
    tooltipContent: tooltipText()

    color: hovered ? theme.modules.bar.pill.hoverBackgroundColor : theme.modules.bar.pill.backgroundColor
    border.width: 0
    border.color: controller.active ? nt.tint(controller.temperature) : nt.offColor

    Connections {
        target: rootNightLightButton.controller

        function onAcknowledged() {
            rootNightLightButton.border.width = 1;
            ackTimer.restart();
        }
    }

    Timer {
        id: ackTimer

        interval: rootNightLightButton.nt.ackDuration
        repeat: false
        onTriggered: rootNightLightButton.border.width = 0
    }

    function tooltipText() {
        const preset = controller.presetName;
        const now = controller.active ? controller.temperature + "K" + (preset ? " (" + preset + ")" : "") : "Off";
        const click = controller.active ? "Left click: turn off" : "Left click: back to " + controller.lastWarm + "K";

        return now + "\n" + click + "\n"
            + "Scroll up: warmer, down: cooler (" + nt.stepKelvin + "K a step)";
    }

    Row {
        spacing: rootNightLightButton.nt.contentSpacing

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: rootNightLightButton.nt.icon
            color: rootNightLightButton.controller.active ? rootNightLightButton.nt.tint(rootNightLightButton.controller.temperature) : rootNightLightButton.nt.offColor
            font.family: rootNightLightButton.theme.iconFontFamily
            font.pixelSize: rootNightLightButton.nt.iconPixelSize

            Behavior on color {
                ColorAnimation {
                    duration: 200
                }
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: rootNightLightButton.controller.active ? rootNightLightButton.controller.temperature + "K" : "off"
            color: rootNightLightButton.controller.active ? rootNightLightButton.nt.textColor : rootNightLightButton.nt.offColor
            font.pixelSize: rootNightLightButton.nt.textPixelSize
            font.bold: true
        }
    }

    overlay: MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton

        onWheel: wheel => {
            if (wheel.angleDelta.y > 0)
                rootNightLightButton.controller.nudge(-rootNightLightButton.nt.stepKelvin);
            else if (wheel.angleDelta.y < 0)
                rootNightLightButton.controller.nudge(rootNightLightButton.nt.stepKelvin);
            wheel.accepted = true;
        }
    }
}
