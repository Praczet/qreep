import QtQuick

QtObject {
    id: rootResumeTheme

    required property QtObject qreep

    // A card per project, side by side, on a thread.
    readonly property int cardWidth: 340
    readonly property int cardHeight: 290
    readonly property int cardGap: 28
    readonly property int cardPadding: 26
    readonly property int radius: 24
    readonly property int threadTail: 140
    // Arriving is a little show; leaving is quick. See components/QreepEntrance.qml.
    readonly property int enterDuration: 700
    readonly property int exitDuration: 600
    readonly property int selectDuration: 220

    readonly property int titlePixelSize: 46
    readonly property int namePixelSize: 26
    readonly property int leadPixelSize: 16
    readonly property int bodyPixelSize: 13
    readonly property int metaPixelSize: 12

    // Cards more than 50% opaque, for the qreep-blurred- Hyprland rule. The page stands
    // on the blurred wallpaper under this scrim; a greeting only on a soft cloud, under
    // 40% so Hyprland does not blur it.
    readonly property color cardColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.82)
    readonly property color scrimColor: Qt.rgba(qreep.background.r, qreep.background.g, qreep.background.b, 0.62)
    readonly property color cloudColor: Qt.rgba(qreep.background.r, qreep.background.g, qreep.background.b, 0.38)
    readonly property color threadColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.3)
    readonly property color borderColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.12)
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
