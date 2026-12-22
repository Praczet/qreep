import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets

// An action's icon in a ring. The ring fills a little when the action is chosen.
Rectangle {
    id: rootPowerIconRing

    required property QtObject pt

    property string icon
    property int iconSize: 18
    property bool chosen: false
    property color tone: rootPowerIconRing.pt.textColor

    radius: width / 2
    height: width
    color: chosen ? Qt.alpha(tone, 0.16) : "transparent"
    border.width: 1.5
    border.color: chosen ? tone : rootPowerIconRing.pt.ringColor

    Behavior on color {
        ColorAnimation {
            duration: 180
        }
    }

    IconImage {
        id: glyph

        anchors.centerIn: parent
        implicitSize: rootPowerIconRing.iconSize
        source: Quickshell.iconPath(rootPowerIconRing.icon, "application-x-executable-symbolic")
        visible: false
    }

    MultiEffect {
        anchors.fill: glyph
        source: glyph
        colorization: 1
        colorizationColor: rootPowerIconRing.chosen ? rootPowerIconRing.tone : rootPowerIconRing.pt.dimColor
    }
}
