import QtQuick

QtObject {
    id: rootExposeTheme

    required property QtObject qreep

    // The desktop shrinking into its place in the map, and growing back out of it.
    readonly property int zoomDuration: 240
    readonly property int fadeDuration: 120

    readonly property int sideMargin: 90
    readonly property int topMargin: 96
    readonly property int bottomMargin: 124
    readonly property int gap: 44
    readonly property int labelHeight: 62
    // Of the screen height, so one lonely workspace still looks like a map.
    readonly property real maxTileHeight: 0.62

    readonly property int tileRadius: 20
    readonly property int labelPixelSize: 26
    readonly property int labelHintPixelSize: 15
    // Hyprland's own window rounding, which the previews shrink along with.
    readonly property int windowRounding: 15
    readonly property int selectedBorderWidth: 3
    readonly property real selectedScale: 1.045
    readonly property real unmatchedOpacity: 0.14

    readonly property int searchWidth: 560
    readonly property int searchHeight: 50
    readonly property int searchPixelSize: 18
    readonly property int captionIconSize: 48
    readonly property int captionTitlePixelSize: 20
    readonly property int captionPixelSize: 14

    // Over the blurred wallpaper.
    readonly property color scrimColor: Qt.rgba(qreep.background.r, qreep.background.g, qreep.background.b, 0.58)
    readonly property color glassColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.72)
    readonly property color glassBorderColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.14)
    readonly property color windowColor: qreep.surfaceContainer
    readonly property color shadowColor: Qt.rgba(0, 0, 0, 0.45)
    readonly property color textColor: qreep.on_surface
    readonly property color dimTextColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.68)
    readonly property color accentColor: qreep.primary
    readonly property color onAccentColor: qreep.on_primary
    readonly property color warningColor: qreep.warningColor
}
