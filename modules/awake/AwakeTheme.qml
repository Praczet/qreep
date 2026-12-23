import QtQuick

QtObject {
    id: rootAwakeTheme

    required property QtObject qreep

    // Bar pill: one cup, and the time left when the hold has an end.
    readonly property string icon: "󰅶"
    readonly property int iconPixelSize: 24
    readonly property int textPixelSize: 14
    readonly property int contentSpacing: 6
    readonly property color iconColor: qreep.primary
    readonly property color textColor: qreep.on_surface
    readonly property int ackDuration: 260

    // Hover card on the bar pill.
    readonly property int tooltipWidth: 280
    readonly property int tooltipNumberPixelSize: 26
    readonly property int tooltipBodyPixelSize: 13
    readonly property int tooltipSmallPixelSize: 11
    readonly property color tooltipTextColor: qreep.on_surface
    readonly property color tooltipDimColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.66)
    readonly property color tooltipFaintColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.4)
    readonly property color tooltipTrackColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.16)
}
