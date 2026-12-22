import QtQuick
import Quickshell

QtObject {
    id: rootWayvibesTheme

    required property QtObject qreep

    // Full path: the shell's PATH does not always include ~/.local/bin.
    readonly property string command: Quickshell.env("HOME") + "/.local/bin/wayvibes-manager"
    readonly property int refreshInterval: 30000

    // Symbolic keycaps: drawn white, tinted with the colours below in QML,
    // so Bloom repaints them like any glyph. Sources live in ~/Documents/Art/Qreep.
    readonly property url onIcon: Qt.resolvedUrl("../../../../assets/bar/qreep_wayvibes_on_icon.svg")
    readonly property url offIcon: Qt.resolvedUrl("../../../../assets/bar/qreep_wayvibes_off_icon.svg")
    // The keycap is wider than tall (126:90); height drives, width follows.
    readonly property int iconPixelSize: 18
    readonly property int iconWidth: Math.round(iconPixelSize * 126 / 90)

    readonly property color onColor: qreep.primary
    readonly property color offColor: qreep.on_surface_variant
    readonly property color errorColor: qreep.error
    readonly property real offOpacity: 0.55
    readonly property real busyOpacity: 0.4

    // Hover card on the bar pill.
    readonly property int tooltipWidth: 320
    readonly property int tooltipNumberPixelSize: 26
    readonly property int tooltipBodyPixelSize: 13
    readonly property int tooltipSmallPixelSize: 11
    readonly property color tooltipTextColor: qreep.on_surface
    readonly property color tooltipDimColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.66)
    readonly property color tooltipFaintColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.4)
    readonly property color tooltipTrackColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.16)

    // Tooltip rows. Rich text, so colours go in as hex strings.
    readonly property color tooltipLabelColor: qreep.on_surface_variant
    readonly property color tooltipValueColor: qreep.on_surface
    readonly property color tooltipOnColor: qreep.primary
    readonly property color tooltipOffColor: qreep.on_surface_variant

    // Per-device loudness, whole percent of the PipeWire stream volume. It
    // scales on top of wayvibes-manager's own -v, which stays the base level.
    // Saved in settings.json by the popup and QyUI; 100 means "as the script set it".
    readonly property int keyboardVolume: qreep.config.int("bar.wayvibes.keyboardVolume", 100, 0, 100)
    readonly property int mouseVolume: qreep.config.int("bar.wayvibes.mouseVolume", 100, 0, 100)
    readonly property int volumeStep: 5

    // Right-click popup: on/off and one volume slider per device.
    readonly property int popupWidth: 270
    readonly property int popupPadding: 14
    readonly property int popupRadius: 14
    readonly property int popupTopOffset: 10
    readonly property int popupRowSpacing: 10
    readonly property int popupHeaderHeight: 36
    readonly property int popupLabelSpacing: 4
    readonly property int popupTitlePixelSize: 14
    readonly property int popupBodyPixelSize: 13
    readonly property int popupMetaPixelSize: 11
    readonly property color textColor: qreep.on_surface
    readonly property color mutedTextColor: qreep.on_surface_variant

    readonly property real pulseScale: 1.16
    readonly property int pulseOutDuration: 140
    readonly property int pulseInDuration: 180
}
