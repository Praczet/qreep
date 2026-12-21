import QtQuick

QtObject {
    id: rootDoctorTheme

    required property QtObject qreep

    readonly property int checkInterval: 5 * 60 * 1000
    // The session is still waking up; let services settle before judging them.
    readonly property int firstCheckDelay: 20000

    readonly property string icon: "󰓙"
    readonly property int iconPixelSize: 24
    readonly property int countPixelSize: 14
    readonly property int contentSpacing: 6

    readonly property int cardWidth: 640
    readonly property int cardMargin: 18
    readonly property int padding: 20
    readonly property int radius: 14
    readonly property int gap: 12
    readonly property int rowPadding: 12
    readonly property int rowRadius: 10
    readonly property int lineSpacing: 6
    readonly property int animationDuration: 150
    readonly property int copiedDuration: 1500

    readonly property int titlePixelSize: 16
    readonly property int namePixelSize: 15
    readonly property int bodyPixelSize: 13
    readonly property int metaPixelSize: 12

    // More than 50% opaque, for the qreep-blurred- Hyprland rule.
    readonly property color cardColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.82)
    readonly property color borderColor: qreep.outline
    readonly property color selectedColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.08)
    readonly property color commandColor: Qt.rgba(qreep.surfaceContainerHighest.r, qreep.surfaceContainerHighest.g, qreep.surfaceContainerHighest.b, 0.7)
    readonly property color textColor: qreep.on_surface
    readonly property color dimColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.68)
    readonly property color accentColor: qreep.primary
    readonly property color warningColor: qreep.warningColor
    readonly property color urgentColor: qreep.error

    function levelColor(level) {
        return level === "urgent" ? urgentColor : level === "warning" ? warningColor : textColor;
    }
}
