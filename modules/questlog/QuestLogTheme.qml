import QtQuick

// The journal. The floating cards still use the global colours directly.
QtObject {
    id: rootQuestLogTheme

    required property QtObject qreep

    readonly property int animationDuration: 260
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

    readonly property color scrimColor: Qt.rgba(qreep.background.r, qreep.background.g, qreep.background.b, 0.62)
    readonly property color cardColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.62)
    readonly property color wideCardColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.84)
    readonly property color borderColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.1)
    readonly property color trackColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.16)
    readonly property color textColor: qreep.on_surface
    readonly property color dimColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.66)
    readonly property color accentColor: qreep.primary
    readonly property color waitingColor: qreep.warningColor
    readonly property color doneColor: qreep.successColor
}
