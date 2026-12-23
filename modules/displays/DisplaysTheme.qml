import QtQuick

QtObject {
    id: rootDisplaysTheme

    required property QtObject qreep

    // Which frame Displays uses: "window" (the default) or "page" (full screen).
    readonly property string mode: qreep.config.choice("displays.mode", "window", ["window", "page"])

    // Arriving and leaving. Linear: QreepEntrance shapes each piece with its own curve.
    readonly property int enterDuration: 680
    readonly property int exitDuration: 700
    // Monitors settle into place on a spring.
    readonly property real cardSpring: 4.2
    readonly property real cardDamping: 0.36
    readonly property int settleDelay: 250

    readonly property int windowWidth: 1240
    readonly property int windowHeight: 860
    readonly property int pageWidth: 1560
    readonly property int pageHeight: 960
    readonly property int panelPadding: 24
    readonly property int panelRadius: 14
    readonly property int sectionSpacing: 20
    readonly property int frameRadius: 28
    readonly property int detailsWidth: 390
    readonly property int detailsPadding: 26
    readonly property int groupSpacing: 18
    readonly property int headingSpacing: 8
    readonly property int profileGap: 56
    readonly property int canvasPadding: 44
    // Screen pixels to canvas pixels, at most. Without a cap a lone laptop
    // panel fills the canvas and looks like the biggest monitor ever sold.
    readonly property real canvasMaxRatio: 0.18
    readonly property int offRowSpacing: 14
    readonly property int offCardHeight: 116
    readonly property int cardRadius: 14
    readonly property int cardPadding: 10
    readonly property int cardBorderWidth: 1
    readonly property int cardSelectedBorderWidth: 2
    readonly property real offCardOpacity: 0.6
    readonly property int profileFieldWidth: 190
    readonly property int modeRowHeight: 36

    readonly property int profilePixelSize: 34
    readonly property int namePixelSize: 26
    readonly property int cardTitlePixelSize: 16
    readonly property int bodyPixelSize: 14
    readonly property int smallPixelSize: 13
    readonly property int headingPixelSize: 12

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
    readonly property int confirmCardWidth: 400
    readonly property int confirmCardPadding: 30
    readonly property int confirmCardRadius: 28
    readonly property int confirmNumberPixelSize: 72

    // Identify: the big card shown on the monitor you clicked.
    // nf-md-monitor and nf-md-laptop.
    readonly property string externalIcon: "󰍹"
    readonly property string internalIcon: "󰌢"
    readonly property int identifyDuration: 2000
    readonly property int identifyCardWidth: 460
    readonly property int identifyCardPadding: 30
    readonly property int identifyCardRadius: 28
    readonly property int identifyIconPixelSize: 112
    readonly property int identifyTitlePixelSize: 30
    readonly property int identifySubtitlePixelSize: 16

    readonly property color panelColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.96)
    readonly property color scrimColor: Qt.rgba(qreep.background.r, qreep.background.g, qreep.background.b, 0.62)
    // A touch lighter than the window, or see-through dark over the wallpaper.
    readonly property color frameColor: mode === "page" ? Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.62) : Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.045)
    readonly property color cardColor: qreep.surfaceContainerHigh
    // Over the wallpaper inside a monitor, so its name stays readable.
    readonly property color cardShadeColor: Qt.rgba(qreep.background.r, qreep.background.g, qreep.background.b, 0.58)
    readonly property color cardHoverShadeColor: Qt.rgba(qreep.background.r, qreep.background.g, qreep.background.b, 0.44)
    readonly property color overlayCardColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.94)
    readonly property color borderColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.1)
    readonly property color cardBorderColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.3)
    readonly property color accentColor: qreep.primary
    readonly property color errorColor: qreep.error
    readonly property color primaryTextColor: qreep.on_surface
    readonly property color secondaryTextColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.66)
    readonly property color faintTextColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.4)
    readonly property string iconFontFamily: qreep.iconFontFamily
}
