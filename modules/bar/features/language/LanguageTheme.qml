import QtQuick

QtObject {
    id: rootLanguageTheme

    required property QtObject qreep

    readonly property int buttonIconPixelSize: 18
    readonly property int buttonTextPixelSize: 13
    readonly property int buttonContentSpacing: 6

    // Hover card.
    readonly property int tooltipWidth: 320
    readonly property int tooltipNumberPixelSize: 26
    readonly property int tooltipBodyPixelSize: 13
    readonly property int tooltipSmallPixelSize: 11
    readonly property color tooltipTextColor: qreep.on_surface
    readonly property color tooltipDimColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.66)
    readonly property color tooltipFaintColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.4)
    readonly property color tooltipTrackColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.16)
    readonly property color tooltipAccentColor: qreep.primary
    readonly property color tooltipWarningColor: qreep.warningColor

    readonly property color primaryTextColor: qreep.on_surface
    readonly property color unavailableColor: qreep.on_surface_variant

    readonly property real pulseScale: 1.14
    readonly property int pulseOutDuration: 140
    readonly property int pulseInDuration: 180
}
