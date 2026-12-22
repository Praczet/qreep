import QtQuick

QtObject {
    id: rootTriageTheme

    required property QtObject qreep

    // Arriving and leaving. Linear: QreepEntrance shapes each piece with its own curve.
    readonly property int enterDuration: 760
    readonly property int exitDuration: 900
    readonly property real glideSpring: 4.2
    readonly property real glideDamping: 0.32

    // --- the page ----------------------------------------------------------------------
    readonly property int pageMargin: 40
    readonly property int gap: 28
    readonly property int padding: 30
    readonly property int radius: 28
    readonly property int listCardWidth: 560
    readonly property int packageCardWidth: 820
    readonly property int cardHeight: 700
    readonly property int numberGap: 80
    readonly property int rowHeight: 50
    readonly property int rowRadius: 16
    readonly property int neighbourhoodHeight: 250
    readonly property int neighbourhoodShown: 7

    // --- the window (Ctrl+Enter) --------------------------------------------------------
    readonly property int windowWidth: 1400
    readonly property int windowHeight: 900
    readonly property int windowMargin: 22
    readonly property int windowNumberGap: 48
    readonly property int windowNumberPixelSize: 42
    readonly property color windowColor: qreep.surface

    // --- type ------------------------------------------------------------------------
    readonly property int numberPixelSize: 64
    readonly property int captionPixelSize: 16
    readonly property int headingPixelSize: 13
    readonly property int namePixelSize: 34
    readonly property int bodyPixelSize: 15
    readonly property int smallPixelSize: 13

    // --- colour ------------------------------------------------------------------------
    readonly property color scrimColor: Qt.rgba(qreep.background.r, qreep.background.g, qreep.background.b, 0.62)
    readonly property color cardColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.62)
    readonly property color borderColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.1)
    readonly property color fieldColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.06)
    readonly property color glideColor: Qt.rgba(qreep.primary.r, qreep.primary.g, qreep.primary.b, 0.13)
    readonly property color lineColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.22)
    readonly property color textColor: qreep.on_surface
    readonly property color dimColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.66)
    readonly property color faintColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.38)
    readonly property color accentColor: qreep.primary
    readonly property color onAccentColor: qreep.on_primary

    // Decisions. The Upchecker panel borrows these three.
    readonly property color successColor: qreep.successColor
    readonly property color warningColor: qreep.warningColor
    readonly property color errorColor: qreep.error

    function decisionColor(kind) {
        switch (kind) {
        case "keep":
            return successColor;
        case "investigate":
            return warningColor;
        case "plan-remove":
            return errorColor;
        case "skip":
            return dimColor;
        default:
            return faintColor;
        }
    }

    function decisionLabel(kind) {
        return ({
                "keep": "keep",
                "investigate": "investigate",
                "plan-remove": "plan remove",
                "skip": "skip"
            })[kind] || "";
    }
}
