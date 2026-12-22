import QtQuick
import Quickshell

QtObject {
    id: rootThemeModeTheme

    required property QtObject qreep

    // Full path: the shell's PATH does not always include ~/.local/bin.
    readonly property string command: Quickshell.env("HOME") + "/.local/bin/spore"

    // Waning crescent, not the night-light moon next door: two moons that look
    // alike would be one moon too many.
    readonly property string darkIcon: "󰽥"
    readonly property string lightIcon: "󰖙"
    readonly property int iconPixelSize: 20

    readonly property color iconColor: qreep.primary
    readonly property color offColor: qreep.on_surface_variant
    readonly property color errorColor: qreep.error
    readonly property real busyOpacity: 0.35
    readonly property int breathDuration: 900

    // Hover card on the bar pill.
    readonly property int tooltipWidth: 320
    readonly property int tooltipNumberPixelSize: 26
    readonly property int tooltipBodyPixelSize: 13
    readonly property int tooltipSmallPixelSize: 11
    readonly property color tooltipTextColor: qreep.on_surface
    readonly property color tooltipDimColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.66)
    readonly property color tooltipFaintColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.4)
    readonly property color tooltipTrackColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.16)

    readonly property real pulseScale: 1.16
    readonly property int pulseOutDuration: 140
    readonly property int pulseInDuration: 180

    // Right-click popup: the switch, then one row per light/dark pair.
    readonly property int popupWidth: 290
    readonly property int popupPadding: 14
    readonly property int popupRadius: 14
    readonly property int popupTopOffset: 10
    readonly property int popupRowSpacing: 6
    readonly property int popupRowHeight: 40
    readonly property int popupRowRadius: 8
    readonly property int popupRowPadding: 10
    readonly property int popupTitlePixelSize: 14
    readonly property int popupBodyPixelSize: 13
    readonly property int popupMetaPixelSize: 11
    readonly property string popupMarkIcon: "󰗠"
    readonly property int popupMarkPixelSize: 18
    readonly property color textColor: qreep.on_surface
    readonly property color mutedTextColor: qreep.on_surface_variant
    readonly property color popupAccentColor: qreep.primary
    readonly property color popupSelectedColor: Qt.rgba(qreep.primary.r, qreep.primary.g, qreep.primary.b, 0.2)
}
