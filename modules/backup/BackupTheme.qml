import QtQuick

// The backup page. Same family as the QuestLog journal: light numbers, big cards,
// a wave.
QtObject {
    id: rootBackupTheme

    required property QtObject qreep

    // While open, so a backup that starts or ends shows up without a click.
    readonly property int refreshInterval: 10000
    readonly property int animationDuration: 260
    // Arriving is a little show; leaving is quick. See components/QreepEntrance.qml.
    readonly property int enterDuration: 760
    // Long enough to watch the cards leave; the page lets clicks through meanwhile.
    readonly property int exitDuration: 900
    readonly property int copiedDuration: 1500
    // Older than this, the last backup is called stale. The timer runs daily.
    readonly property real staleAfter: 2 * 86400

    readonly property int wideCard: 1240
    readonly property int narrowCard: 330
    readonly property int topRowHeight: 400
    readonly property int bottomRowHeight: 330
    readonly property int gap: 28
    readonly property int rowGap: 28
    readonly property int padding: 36
    readonly property int radius: 28
    readonly property int pageMargin: 40

    readonly property int numberPixelSize: 64
    readonly property int captionPixelSize: 16
    readonly property int headingPixelSize: 13
    readonly property int namePixelSize: 22
    readonly property int bodyPixelSize: 15
    readonly property int smallPixelSize: 13

    // Four weeks of days, as beads on a wave.
    readonly property int waveHeight: 190
    readonly property real waveAmplitude: 62
    readonly property real waveTurns: 1.25
    readonly property int beadSize: 15
    readonly property int beadTodaySize: 22
    // A day whose size is known (history file) grows with what it added, up to this.
    readonly property real beadGrowth: 1.7
    readonly property int ringSize: 150

    readonly property color scrimColor: Qt.rgba(qreep.background.r, qreep.background.g, qreep.background.b, 0.62)
    readonly property color cardColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.62)
    readonly property color wideCardColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.84)
    readonly property color borderColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.1)
    readonly property color trackColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.16)
    readonly property color commandColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.06)
    readonly property color textColor: qreep.on_surface
    readonly property color dimColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.66)
    readonly property color faintColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.22)
    readonly property color hollowColor: qreep.surface
    readonly property color accentColor: qreep.primary
    readonly property color goodColor: qreep.successColor
    readonly property color warningColor: qreep.warningColor
    readonly property color badColor: qreep.error

    // A finished backup takes its target's colour; trouble keeps its own.
    function dayColor(day) {
        if (day.result === "done")
            return day.profile === "home" ? homeColor : day.profile === "work" ? workColor : goodColor;
        return resultColor(day.result);
    }

    readonly property color homeColor: qreep.primary
    readonly property color workColor: qreep.successColor

    function resultColor(result) {
        switch (result) {
        case "done":
            return goodColor;
        case "failed":
            return badColor;
        case "skipped":
            return warningColor;
        case "running":
            return accentColor;
        default:
            return faintColor;
        }
    }
}
