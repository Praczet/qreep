import QtQuick

QtObject {
    id: rootClipboardTheme

    required property QtObject qreep

    readonly property int maxItems: 40

    // --- the deck: a fan of cards along the bottom of the screen ---
    readonly property int cardWidth: 240
    readonly property int cardHeight: 200
    readonly property int cardRadius: 20
    readonly property int footerHeight: 38
    // Room from the bottom edge to the selected card's bottom.
    readonly property int deckBottom: 70
    readonly property int deckMargin: 60
    // Where the selected card likes to be, as a part of the screen's width.
    readonly property real deckFocus: 0.42
    // Each card away from the selected one: this much smaller, down to minScale.
    readonly property real deckShrink: 0.08
    readonly property real deckMinScale: 0.55
    // How much further cards overlap (1 is edge to edge).
    readonly property real deckOverlap: 0.68
    readonly property int deckGap: 26
    // They sink and tilt as they go, like a hand of cards.
    readonly property real deckSink: 1.6
    readonly property int deckMaxSink: 60
    readonly property real deckTilt: 1.6
    readonly property int deckMaxTilt: 9
    readonly property int deckFadeFrom: 9
    readonly property int deckFadeTo: 14
    // How far the selected card lifts above the rest.
    readonly property real selectedScale: 1.06

    // --- motion ---
    // The deck slides on a spring: lower damping, more sway.
    readonly property real slideSpring: 3.2
    readonly property real slideDamping: 0.32
    readonly property int selectDuration: 200
    readonly property int enterDuration: 650
    readonly property int exitDuration: 380

    // --- type ---
    readonly property int queryPixelSize: 40
    readonly property int shortTextPixelSize: 22
    readonly property int textPixelSize: 14
    readonly property int codePixelSize: 12
    readonly property int colorPixelSize: 22
    readonly property int bodyPixelSize: 13
    readonly property int metaPixelSize: 11

    // --- colour ---
    // Cards over 50% opaque, everything else under 40%, for the qreep-blurred-
    // Hyprland rule: only the cards blur.
    readonly property color cardColor: withAlpha(qreep.surfaceContainer, 0.96)
    // The pill above the deck with what you typed; over 50% so Hyprland blurs it.
    readonly property color pillColor: withAlpha(qreep.surface, 0.78)
    readonly property int pillPadding: 14
    readonly property color codeWellColor: withAlpha(qreep.background, 0.55)
    readonly property color imageFooterColor: withAlpha(qreep.background, 0.85)
    readonly property color buttonColor: withAlpha(qreep.surfaceContainerHighest, 0.92)
    readonly property color pinColor: qreep.tertiary
    readonly property color cardGlowColor: withAlpha(qreep.primary, 0.45)
    // The shadow the deck stands in, rising from the bottom edge.
    readonly property color floorColor: withAlpha(qreep.background, 0.38)
    readonly property color threadColor: withAlpha(qreep.on_surface, 0.28)
    // The F1 sheet floats over whatever is behind: solid enough to read.
    readonly property color sheetColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.96)
    readonly property color keyColor: withAlpha(qreep.surfaceContainerHighest, 0.82)
    readonly property color primaryTextColor: qreep.on_surface
    readonly property color secondaryTextColor: qreep.on_surface_variant
    readonly property color accentColor: qreep.primary
    readonly property color errorColor: qreep.error
    // Forgetting the history: the dialog's edge and its button.
    readonly property color dangerColor: qreep.error
    readonly property color onDangerColor: qreep.background
    readonly property color borderColor: withAlpha(qreep.on_surface, 0.12)
    readonly property color selectedBorderColor: qreep.primary

    function withAlpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }
}
