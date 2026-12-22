import QtQuick

QtObject {
    id: rootMonitorProfileTheme

    required property QtObject qreep

    readonly property int buttonIconPixelSize: 24
    readonly property int buttonTextPixelSize: 14
    readonly property int buttonContentSpacing: 8

    readonly property real pulseScale: 1.2
    readonly property real pulseRotation: 15
    readonly property real pulseSettleScale: 1.1
    readonly property real pulseRotationSettle: 5
    readonly property int pulseOutDuration: 200
    readonly property int pulseSettleDuration: 150
    readonly property int pulseInDuration: 200

    // Right-click popup: the profiles for the screens connected now.
    readonly property int popupWidth: 250
    readonly property int popupPadding: 12
    readonly property int popupRadius: 14
    readonly property int popupTopOffset: 10
    readonly property int popupRowSpacing: 4
    readonly property int popupRowHeight: 34
    readonly property int popupRowRadius: 8
    readonly property int popupRowPadding: 10
    readonly property int popupTitlePixelSize: 14
    readonly property int popupBodyPixelSize: 13

    // Tooltip: the profile's name, and a map of the screens drawn to scale.
    readonly property int tooltipNamePixelSize: 22
    readonly property int tooltipBodyPixelSize: 12
    readonly property int tooltipSmallPixelSize: 11
    readonly property int tooltipMapWidth: 300
    readonly property int tooltipMapHeight: 96
    readonly property int tooltipMapGap: 10
    readonly property int tooltipGhostWidth: 58
    readonly property color accentColor: qreep.primary
    readonly property color textColor: qreep.on_surface
    readonly property color dimColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.62)
    readonly property color faintColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.35)
}
