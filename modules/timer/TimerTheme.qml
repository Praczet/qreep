import QtQuick

QtObject {
    id: rootTimerTheme

    required property QtObject qreep

    // Arriving and leaving. Linear: QreepEntrance shapes each piece with its own curve.
    readonly property int enterDuration: 760
    readonly property int exitDuration: 900

    // --- the page ----------------------------------------------------------------------
    readonly property int gap: 12
    readonly property int pageGap: 44
    readonly property int padding: 30
    readonly property int radius: 28
    readonly property int cardWidth: 580
    readonly property int ringSize: 340
    readonly property int ringStrokeWidth: 8
    readonly property int ringDotSize: 20
    readonly property int controlHeight: 40

    readonly property int displayPixelSize: 72
    readonly property int labelPixelSize: 20
    readonly property int captionPixelSize: 16
    readonly property int bodyPixelSize: 15

    // --- the bar pill --------------------------------------------------------------------
    readonly property int pillContentSpacing: 8
    readonly property int pillPieSize: 24
    readonly property int pillPieStrokeWidth: 2
    readonly property int pillTimePixelSize: 14
    readonly property int pillDonePixelSize: 12

    readonly property int tooltipWidth: 300
    readonly property int tooltipNumberPixelSize: 26
    readonly property int tooltipBodyPixelSize: 13
    readonly property int tooltipSmallPixelSize: 11

    // --- colour ------------------------------------------------------------------------
    readonly property color scrimColor: Qt.rgba(qreep.background.r, qreep.background.g, qreep.background.b, 0.62)
    readonly property color cardColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.62)
    readonly property color borderColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.1)
    readonly property color fieldColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.06)
    readonly property color trackColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.16)
    readonly property color textColor: qreep.on_surface
    readonly property color dimColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.66)
    readonly property color faintColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.4)
    readonly property color accentColor: qreep.primary
    readonly property color onAccentColor: qreep.on_primary
    readonly property color doneColor: qreep.warningColor
    readonly property color errorTextColor: qreep.error

    // The pill's pie.
    readonly property color progressTrackColor: Qt.rgba(qreep.surfaceContainerHighest.r, qreep.surfaceContainerHighest.g, qreep.surfaceContainerHighest.b, 0.74)
    readonly property color progressFillColor: qreep.primary
    readonly property color actionTextColor: qreep.on_primary
}
