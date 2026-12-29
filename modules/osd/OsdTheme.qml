import QtQuick

QtObject {
    id: rootOsdTheme

    required property QtObject qreep

    readonly property color backgroundColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, opacity)
    readonly property color borderColor: qreep.outline
    readonly property color primaryTextColor: qreep.on_surface
    readonly property color secondaryTextColor: qreep.on_surface_variant
    readonly property color accentColor: qreep.primary
    readonly property color iconColor: qreep.on_primary
    readonly property real iconColorization: 1
    readonly property real iconBrightness: 1.2
    readonly property int panelHeight: 160
    readonly property int topMargin: 58
    readonly property int screenPadding: 24
    readonly property int horizontalPadding: 22
    readonly property int verticalPadding: 14
    readonly property int radius: 14
    readonly property int borderWidth: 1
    readonly property real opacity: 0.5
    readonly property int titleTextPixelSize: 15
    readonly property int messageTextPixelSize: 13
    readonly property int iconSize: 30
    readonly property int contentSpacing: 12
    readonly property int textSpacing: 3
    readonly property int progressCardWidth: 450
    readonly property int progressIconSize: 84
    readonly property int progressTitleTextPixelSize: 30
    readonly property int progressMessageTextPixelSize: 18
    readonly property int progressHeight: 8
    readonly property int progressSpacing: 18
    // Message sizes: multiplies text, icon, padding and the default widths.
    readonly property var sizeScales: ({
            "small": 0.8,
            "normal": 1,
            "large": 2
        })
    readonly property string defaultSize: "normal"
    readonly property int maxWidth: 600
    readonly property int playerQueryDelay: 120
    readonly property int playerSecondLookDelay: 500
    // The media keys' card.
    readonly property int playerCoverSize: 168
    readonly property int playerCoverRadius: 18
    readonly property int playerPadding: 12
    readonly property int playerSpacing: 20
    readonly property int playerSignSize: 60
    readonly property int playerSignPixelSize: 30
    readonly property int playerTitlePixelSize: 20
    readonly property int playerArtistPixelSize: 15
    readonly property int playerMinWidth: 480
    readonly property int playerMaxWidth: 640
    readonly property int playerRadius: 28
    // Volume, microphone, brightness.
    readonly property int levelWidth: 400
    readonly property int levelSignSize: 64
    readonly property int levelSignPixelSize: 34
    readonly property int levelBarHeight: 8
    readonly property int levelMoveDuration: 140
    readonly property color playerSoftColor: Qt.alpha(qreep.on_surface, 0.08)
    readonly property color playerRimColor: Qt.alpha(qreep.on_surface, 0.14)
    readonly property int defaultDuration: 1600
    readonly property string defaultPosition: "bottom"
    readonly property int testButtonLeftMargin: 4
    readonly property int testButtonTextPixelSize: 13
}
