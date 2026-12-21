import QtQuick

QtObject {
    id: rootResumeTheme

    required property QtObject qreep

    readonly property int cardWidth: 620
    readonly property int cardMargin: 18
    readonly property int padding: 20
    readonly property int radius: 14
    readonly property int gap: 12
    readonly property int rowPadding: 12
    readonly property int rowRadius: 10
    readonly property int lineSpacing: 5
    readonly property int animationDuration: 150

    readonly property int titlePixelSize: 16
    readonly property int namePixelSize: 15
    readonly property int bodyPixelSize: 13
    readonly property int metaPixelSize: 12

    // More than 50% opaque, for the qreep-blurred- Hyprland rule.
    readonly property color cardColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.82)
    readonly property color borderColor: qreep.outline
    readonly property color selectedColor: Qt.rgba(qreep.primary.r, qreep.primary.g, qreep.primary.b, 0.16)
    readonly property color selectedBorderColor: qreep.primary
    readonly property color textColor: qreep.on_surface
    readonly property color dimColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.68)
    readonly property color accentColor: qreep.primary
    readonly property color waitingColor: qreep.warningColor
    readonly property color errorColor: qreep.error

    // Away this long, by the clock, and the card greets you.
    readonly property int awayMinutes: 45
    readonly property int idleSeconds: 120
    // The same after unlocking, when the screen was locked this long. 0 means every time.
    readonly property int lockedMinutes: 5
    // It leaves by itself when nobody asked for it.
    readonly property int greetingDuration: 90000
}
