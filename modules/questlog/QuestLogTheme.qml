import QtQuick

// The journal, and the wave in the bar.
QtObject {
    id: rootQuestLogTheme

    required property QtObject qreep

    readonly property int animationDuration: 260
    // The journal arriving is a little show; leaving is quick. See components/QreepEntrance.qml.
    readonly property int enterDuration: 760
    // Long enough to watch the cards leave; the page lets clicks through meanwhile.
    readonly property int exitDuration: 900
    readonly property int trailDuration: 700

    readonly property int wideCard: 1240
    readonly property int narrowCard: 330
    readonly property int cardHeight: 600
    readonly property int gap: 28
    readonly property int padding: 40
    readonly property int radius: 28

    readonly property int numberPixelSize: 64
    readonly property int captionPixelSize: 16
    readonly property int projectPixelSize: 24
    readonly property int questPixelSize: 36
    readonly property int stepPixelSize: 23
    readonly property int bodyPixelSize: 16

    readonly property int waveWidth: 116
    readonly property int waveHeight: 36
    readonly property int waveSpacing: 22
    readonly property int waveMargin: 7
    readonly property int waveDuration: 700
    readonly property int pillPixelSize: 14
    readonly property int tooltipPixelSize: 12
    readonly property int tooltipNameWidth: 84
    readonly property int tooltipTextWidth: 330
    readonly property int newsWidth: 360
    readonly property int newsDuration: 6000
    readonly property color waveHollowColor: qreep.surface

    readonly property color scrimColor: Qt.rgba(qreep.background.r, qreep.background.g, qreep.background.b, 0.62)
    readonly property color cardColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.62)
    readonly property color wideCardColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.84)
    readonly property color borderColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.1)
    readonly property color trackColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.16)
    readonly property color textColor: qreep.on_surface
    readonly property color dimColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.66)
    readonly property color faintColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.4)
    readonly property color accentColor: qreep.primary
    readonly property color waitingColor: qreep.warningColor
    readonly property color doneColor: qreep.successColor
}
