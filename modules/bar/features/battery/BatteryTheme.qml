import QtQuick

QtObject {
    id: rootBatteryTheme

    required property QtObject qreep

    readonly property int buttonIconPixelSize: 24
    readonly property int buttonTextPixelSize: 14
    readonly property int buttonContentSpacing: 8

    readonly property color primaryTextColor: qreep.on_surface
    readonly property color unavailableColor: qreep.on_surface_variant
    readonly property color lowColor: qreep.warningColor
    readonly property color criticalColor: qreep.error

    // Tooltip: the percentage, a capsule, the time of day it will be full or empty.
    readonly property int tooltipNumberPixelSize: 30
    readonly property int tooltipBodyPixelSize: 13
    readonly property int tooltipSmallPixelSize: 11
    readonly property int tooltipCapsuleWidth: 260
    readonly property int tooltipCapsuleHeight: 12
    readonly property color accentColor: qreep.primary
    readonly property color goodColor: qreep.successColor
    readonly property color textColor: qreep.on_surface
    readonly property color dimColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.62)
    readonly property color faintColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.12)
}
