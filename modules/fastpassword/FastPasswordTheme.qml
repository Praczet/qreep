import QtQuick

QtObject {
    id: rootFastPasswordTheme

    required property QtObject qreep

    // Arriving and leaving. Linear: QreepEntrance shapes each piece with its own curve.
    // Shorter than Triage's: this page stands between Adam and a login form.
    readonly property int enterDuration: 560
    readonly property int exitDuration: 600
    readonly property int noteDuration: 420
    readonly property real glideSpring: 4.2
    readonly property real glideTailSpring: 2.6
    readonly property real glideDamping: 0.32

    // --- the page ----------------------------------------------------------------------
    readonly property int pageMargin: 40
    readonly property int pageGap: 36
    readonly property int gap: 28
    readonly property int padding: 30
    readonly property int radius: 28
    readonly property int listCardWidth: 620
    readonly property int noteCardWidth: 760
    readonly property int cardHeight: 540
    readonly property int numberGap: 80
    readonly property int searchHeight: 40
    readonly property int rowHeight: 54
    readonly property int cardRadius: 16
    // An open note closes after this long without a key, wheel, or pointer move.
    readonly property int noteIdleMilliseconds: 90000

    // --- type ------------------------------------------------------------------------
    readonly property int numberPixelSize: 64
    readonly property int captionPixelSize: 16
    readonly property int headingPixelSize: 13
    readonly property int namePixelSize: 34
    readonly property int bodyPixelSize: 15
    readonly property int smallPixelSize: 13
    readonly property int iconPixelSize: 20
    readonly property string noteFontFamily: "FiraCode Nerd Font"

    // --- colour ------------------------------------------------------------------------
    readonly property color scrimColor: Qt.rgba(qreep.background.r, qreep.background.g, qreep.background.b, 0.62)
    readonly property color cardColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.62)
    readonly property color borderColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.1)
    readonly property color fieldColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.06)
    readonly property color selectedColor: Qt.rgba(qreep.primary.r, qreep.primary.g, qreep.primary.b, 0.13)
    readonly property color textColor: qreep.on_surface
    readonly property color dimColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.66)
    readonly property color faintColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.38)
    readonly property color accentColor: qreep.primary
    readonly property color errorColor: qreep.error
}
