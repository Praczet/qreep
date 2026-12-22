import QtQuick

// The pill, and the page: same family as the QuestLog journal and the backup page.
QtObject {
    id: rootDoctorTheme

    required property QtObject qreep

    readonly property int checkInterval: 5 * 60 * 1000
    // The session is still waking up; let services settle before judging them.
    readonly property int firstCheckDelay: 20000

    // The pill.
    readonly property string icon: "󰓙"
    readonly property int iconPixelSize: 24
    readonly property int countPixelSize: 14

    // Hover card on the pill: the count, then each problem with its level down the side.
    readonly property int tooltipWidth: 380
    readonly property int tooltipShown: 4
    readonly property int tooltipNumberPixelSize: 26
    readonly property int tooltipBodyPixelSize: 13
    readonly property int tooltipSmallPixelSize: 11
    readonly property color tooltipFaintColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.4)
    readonly property int contentSpacing: 6

    // The page.
    readonly property int animationDuration: 260
    // Arriving is a little show; leaving is quick. See components/QreepEntrance.qml.
    readonly property int enterDuration: 760
    // Long enough to watch the cards leave; the page lets clicks through meanwhile.
    readonly property int exitDuration: 900
    readonly property int copiedDuration: 1500
    readonly property int pageMargin: 40
    readonly property int wideCard: 1040
    readonly property int narrowCard: 300
    // A card grows with its problem; this keeps a short one from looking cramped.
    readonly property int cardMinHeight: 340
    readonly property int gap: 28
    readonly property int padding: 40
    readonly property int radius: 28
    readonly property int ringSize: 120

    readonly property int numberPixelSize: 64
    readonly property int captionPixelSize: 16
    readonly property int headingPixelSize: 13
    readonly property int titlePixelSize: 34
    readonly property int namePixelSize: 20
    readonly property int bodyPixelSize: 16
    readonly property int metaPixelSize: 13

    // The heartbeat across the top.
    readonly property int pulseWidth: 1400
    readonly property int pulseHeight: 120
    readonly property int pulseDuration: 4200

    readonly property color scrimColor: Qt.rgba(qreep.background.r, qreep.background.g, qreep.background.b, 0.62)
    readonly property color cardColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.62)
    readonly property color wideCardColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.84)
    readonly property color borderColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.1)
    readonly property color trackColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.16)
    readonly property color commandColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.06)
    readonly property color textColor: qreep.on_surface
    readonly property color dimColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.66)
    readonly property color accentColor: qreep.primary
    readonly property color goodColor: qreep.successColor
    readonly property color warningColor: qreep.warningColor
    readonly property color urgentColor: qreep.error

    function levelColor(level) {
        return level === "urgent" ? urgentColor : level === "warning" ? warningColor : textColor;
    }
}
