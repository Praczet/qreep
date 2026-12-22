import QtQuick
import "../../../../components" as Components

// A moon that warms with the screen, or a dim moon struck through when off.
// The colour is the reading; the number lives in the tooltip and the popup.
// Shown while hyprsunset answers, so turning it off never loses the
// way back. Two gestures only, and the tooltip says both, because a pill
// whose clicks you have to remember is a pill you stop clicking.
Components.QreepModule {
    id: rootNightLightButton

    required property QtObject controller

    readonly property QtObject nt: theme.modules.nightlight

    tooltipTitle: "Night light"
    tooltipContent: tooltipText()

    // Shown instead of the text above when the bar passes it on.
    readonly property Component tooltipBody: NightLightTooltip {
        nt: rootNightLightButton.nt
        controller: rootNightLightButton.controller
    }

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
        return now + "\n"
            + "Left click: on/off and presets\n"
            + "Scroll up: warmer, down: cooler (" + nt.stepKelvin + "K a step)";
    }

    Item {
        implicitWidth: moon.implicitWidth
        implicitHeight: moon.implicitHeight

        Text {
            id: moon

            anchors.centerIn: parent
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

        // The strike: a pill-coloured cut under a thin line, so it reads as a
        // slash through the moon rather than a scratch on it.
        Rectangle {
            anchors.centerIn: parent
            width: rootNightLightButton.nt.iconPixelSize * 1.05
            height: rootNightLightButton.nt.offStrikeWidth + 2 * rootNightLightButton.nt.offStrikeGap
            rotation: -45
            antialiasing: true
            color: rootNightLightButton.color
            opacity: rootNightLightButton.controller.active ? 0 : 1

            Behavior on opacity {
                NumberAnimation {
                    duration: 200
                }
            }

            Rectangle {
                anchors.centerIn: parent
                width: parent.width
                height: rootNightLightButton.nt.offStrikeWidth
                radius: height / 2
                antialiasing: true
                color: rootNightLightButton.nt.offColor
            }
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
