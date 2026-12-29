import QtQuick

// The city page: the calendar page's sizes, so the two look like one family.
QtObject {
    id: rootCityTheme

    required property QtObject qreep

    // "cards", or "crt": everything on the page is an old green screen. Ctrl+T.
    readonly property string look: qreep.config.choice("city.look", "cards", ["cards", "crt"])
    // The AI is mayor (CityBody says so): the page is its own, in its colour, on screens.
    property bool ai: false
    property color aiColor: "#3df2a0"
    // While it stares, every card is a piece of one eye as large as this item.
    property Item stage: null
    // The mouse, in the coordinates of the window: what its eyes look at.
    property point gaze
    // While the page starts, the screens with a `bootOrder` from here on still boot
    // (CityBody counts it up).
    property int powered: 99
    // "asking", "answered" or "failed"; a line every so many milliseconds; clerk.json's words.
    property string bootState: "asking"
    property int bootStep: 110
    property var bootWords: null
    readonly property bool crt: ai || look === "crt"

    // Linear: QreepEntrance shapes each piece with its own curve.
    readonly property int enterDuration: 760
    readonly property int exitDuration: 900

    // --- layout --------------------------------------------------------------------
    readonly property int pageMargin: 40
    readonly property int pageSpacing: 36
    readonly property int gap: 28
    readonly property int padding: 40
    readonly property int radius: 28
    readonly property int airWidth: 400
    readonly property int todayWidth: 560
    readonly property int skyWidth: 440
    // Four tubes, each with the proportions of GovTube's billboard.
    readonly property int screensWidth: 560
    readonly property int tubeGap: 14
    readonly property int tubeRadius: 18
    readonly property int cardHeight: 600
    readonly property int consoleWidth: 1360
    readonly property int consoleHeight: 880

    // --- the window (Ctrl+Enter) -----------------------------------------------------
    readonly property int windowWidth: 1500
    readonly property int windowHeight: 860
    readonly property int windowMargin: 22
    readonly property int windowSpacing: 20
    // Smaller than this, the window scales its content instead of squeezing it.
    readonly property real windowMinShare: 0.86
    readonly property int windowMinCardHeight: 540
    readonly property color windowColor: qreep.surface

    // --- the air ---------------------------------------------------------------------
    // Room above the thickest air for the card's own heading.
    readonly property int airTop: 84
    readonly property int waveHeight: 7
    readonly property int waveLength: 300
    readonly property int waveDuration: 16000
    readonly property int labelStep: 52

    // --- type ------------------------------------------------------------------------
    readonly property string fontFamily: crt ? "monospace" : Qt.application.font.family
    readonly property int consolePixelSize: 17
    readonly property int headingPixelSize: 56
    readonly property int heroPixelSize: 72
    readonly property int titlePixelSize: 20
    readonly property int bodyPixelSize: 15
    readonly property int smallPixelSize: 12
    readonly property int moonSize: 76

    // --- colour ------------------------------------------------------------------------
    readonly property color scrimColor: Qt.rgba(qreep.background.r, qreep.background.g, qreep.background.b, 0.5)
    // The old green screens. The same green in every theme, as the tubes were built.
    readonly property color tubeColor: ai ? aiColor : "#41ff7a"
    readonly property color tubeGlassColor: "#07150b"
    // The Unclaimed, on a screen they took. The ghosts are the split colours of its text.
    readonly property color hackedColor: "#ff8fa8"
    readonly property color ghostColor: "#ff4d5e"
    readonly property color otherGhostColor: "#2ff3e0"
    readonly property color ink: crt ? tubeColor : qreep.on_surface
    readonly property color cardColor: crt ? tubeGlassColor : Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.3)
    // A page full of small text needs a little more glass behind it.
    readonly property color consoleColor: crt ? tubeGlassColor : Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.5)
    readonly property color borderColor: Qt.alpha(ink, crt ? 0.45 : 0.1)
    readonly property color trackColor: Qt.alpha(ink, crt ? 0.16 : 0.08)
    readonly property color textColor: ink
    readonly property color dimColor: Qt.alpha(ink, crt ? 0.66 : 0.78)
    readonly property color faintColor: Qt.alpha(ink, crt ? 0.4 : 0.55)
    // What is lit burns brighter: a tube has no second colour.
    readonly property color accentColor: crt ? "#c4ffd4" : qreep.primary
    readonly property color eventColor: crt ? tubeColor : qreep.tertiary
    readonly property color warningColor: qreep.warningColor
    // What WeatherMoon.qml asks its theme for.
    readonly property color moonColor: Qt.alpha(ink, 0.9)
    readonly property color moonDarkColor: Qt.alpha(ink, 0.12)
}
