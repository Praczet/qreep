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
    // A line on the todo card.
    readonly property int todoHeight: 28
    // The notes on the line above them.
    readonly property int noteWidth: 270
    readonly property int noteLineHeight: 190
    // The bar pill and its tooltip.
    readonly property int strandWidth: 40
    readonly property int strandHeight: 20
    readonly property int tooltipWidth: 340
    // Arriving is a little show; leaving is quick. See components/QreepEntrance.qml.
    readonly property int enterDuration: 700
    readonly property int exitDuration: 600
    readonly property int selectDuration: 220

    readonly property int titlePixelSize: 46
    readonly property int namePixelSize: 26
    readonly property int leadPixelSize: 16
    readonly property int bodyPixelSize: 13
    readonly property int metaPixelSize: 12

    // Cards of glass. They can be this clear because the page brings its own blurred
    // wallpaper and scrim, which cover the layer; Hyprland's blur has nothing to do here.
    readonly property color glassTopColor: Qt.alpha(Qt.tint(qreep.surface, Qt.alpha(qreep.on_surface, 0.16)), 0.42)
    readonly property color glassBottomColor: Qt.alpha(qreep.surface, 0.22)
    readonly property color knotColor: qreep.surface
    readonly property color scrimColor: Qt.rgba(qreep.background.r, qreep.background.g, qreep.background.b, 0.62)
    readonly property color threadColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.3)
    readonly property color borderColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.18)
    readonly property color selectedBorderColor: qreep.primary
    readonly property color textColor: qreep.on_surface
    readonly property color dimColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.68)
    readonly property color accentColor: qreep.primary
    readonly property color waitingColor: qreep.warningColor
    readonly property color errorColor: qreep.error
    readonly property color badgeTextColor: qreep.surface

    // Away this long, by the clock, and the card greets you.
    readonly property int awayMinutes: 45
    readonly property int idleSeconds: 120
    // The same after unlocking, when the screen was locked this long. 0 means every time.
    readonly property int lockedMinutes: 5
    // Todos with a date: a look at the start, then this often, and at the moment itself.
    readonly property int reminderFirstDelay: 30000
    readonly property int reminderInterval: 120000
    // It leaves by itself when nobody asked for it.
    readonly property int greetingDuration: 90000
}
