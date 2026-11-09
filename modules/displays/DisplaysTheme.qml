import QtQuick

QtObject {
    id: rootDisplaysTheme

    required property QtObject qreep

    readonly property int windowWidth: 1040
    readonly property int windowHeight: 680
    readonly property int panelPadding: 18
    readonly property int panelRadius: 14
    readonly property int sectionSpacing: 14
    readonly property int detailsWidth: 300
    readonly property int detailsPadding: 14
    readonly property int detailRowSpacing: 8
    readonly property int detailLabelWidth: 92
    readonly property int frameRadius: 10
    readonly property int canvasPadding: 36
    // Screen pixels to canvas pixels, at most. Without a cap a lone laptop
    // panel fills the canvas and looks like the biggest monitor ever sold.
    readonly property real canvasMaxRatio: 0.18
    readonly property int offRowSpacing: 10
    readonly property int offCardHeight: 96
    readonly property int cardRadius: 6
    readonly property int cardPadding: 8
    readonly property int cardBorderWidth: 1
    readonly property int cardSelectedBorderWidth: 2
    readonly property real offCardOpacity: 0.6
    readonly property int profileFieldWidth: 180
    readonly property int modeListHeight: 150
    readonly property int modeRowHeight: 24
    readonly property int headingPixelSize: 20
    readonly property int cardTitlePixelSize: 14
    readonly property int bodyPixelSize: 13
    readonly property int smallPixelSize: 11

    readonly property var scaleOptions: ["1", "1.25", "1.5", "1.6", "2"]
    readonly property var rotationOptions: ["0°", "90°", "180°", "270°"]

    // Dragging: pointer travel before a press counts as a drag, and how close
    // (logical pixels) an edge has to be to line up with its neighbour.
    readonly property int dragThreshold: 5
    readonly property int snapDistance: 120

    // Hotplug arrives in bursts while a dock settles.
    readonly property int refreshDebounce: 300

    // Countdown before an unconfirmed layout reverts. The grace is what Lua
    // adds on top, so it only steps in if Qreep died mid-countdown.
    readonly property int confirmSeconds: 15
    readonly property int trialGraceSeconds: 15
    // Least time on the clock when a restart picks a countdown back up.
    readonly property int confirmMinimumSeconds: 5
    readonly property int confirmCardWidth: 380
    readonly property int confirmCardPadding: 22
    readonly property int confirmCardRadius: 14

    // Identify: the big card shown on the monitor you clicked.
    // nf-md-monitor and nf-md-laptop.
    readonly property string externalIcon: "󰍹"
    readonly property string internalIcon: "󰌢"
    readonly property int identifyDuration: 2000
    readonly property int identifyCardWidth: 460
    readonly property int identifyCardPadding: 30
    readonly property int identifyCardRadius: 22
    readonly property int identifyIconPixelSize: 112
    readonly property int identifyTitlePixelSize: 30
    readonly property int identifySubtitlePixelSize: 16

    readonly property color panelColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.96)
    readonly property color frameColor: Qt.rgba(qreep.surfaceContainer.r, qreep.surfaceContainer.g, qreep.surfaceContainer.b, 0.72)
    readonly property color cardColor: qreep.surfaceContainerHigh
    readonly property color cardHoverColor: qreep.surfaceContainerHighest
    readonly property color cardSelectedColor: Qt.rgba(qreep.primary.r, qreep.primary.g, qreep.primary.b, 0.24)
    readonly property color overlayCardColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.94)
    readonly property color borderColor: qreep.outline
    readonly property color accentColor: qreep.primary
    readonly property color errorColor: qreep.error
    readonly property color primaryTextColor: qreep.on_surface
    readonly property color secondaryTextColor: qreep.on_surface_variant
    readonly property string iconFontFamily: qreep.iconFontFamily
}
