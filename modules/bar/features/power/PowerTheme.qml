import QtQuick

QtObject {
    id: rootPowerTheme

    required property QtObject qreep

    readonly property int buttonIconPixelSize: 24

    // Borrowed by the Upchecker panel's buttons. Not used by Power itself any more.
    readonly property color actionBackgroundColor: qreep.primary
    readonly property color actionHoverBackgroundColor: qreep.primaryFixedDim
    readonly property color actionTextColor: qreep.on_primary

    // Arriving and leaving. Linear: QreepEntrance shapes each piece with its own curve.
    readonly property int enterDuration: 620
    readonly property int exitDuration: 700
    // The highlight glides to the chosen row; a spring, so it lands instead of stops.
    readonly property real glideSpring: 4.2
    readonly property real glideDamping: 0.32

    // --- sidebar ---------------------------------------------------------------------
    readonly property int sidebarWidth: 380
    readonly property int sidebarMargin: 15
    readonly property int sidebarRadius: 26
    readonly property int sidebarPadding: 14
    readonly property int rowHeight: 64
    readonly property int rowRadius: 18
    readonly property int rowSpacing: 4
    readonly property int rowIconRing: 40
    readonly property int rowIconSize: 18
    // How far the sidebar drops out of the bar as it arrives.
    readonly property int sidebarTravel: 40

    // --- full screen -------------------------------------------------------------------
    readonly property int clockPixelSize: 96
    readonly property int captionPixelSize: 16
    readonly property int cardWidth: 210
    readonly property int cardHeight: 250
    readonly property int cardRadius: 28
    readonly property int cardGap: 24
    readonly property int cardIconRing: 92
    readonly property int cardIconSize: 34
    readonly property real cardChosenScale: 1.05
    readonly property int pageMargin: 40

    // --- type ------------------------------------------------------------------------
    readonly property int labelPixelSize: 15
    readonly property int namePixelSize: 20
    readonly property int smallPixelSize: 12
    readonly property int footerPixelSize: 14

    // --- colour ------------------------------------------------------------------------
    readonly property color sidebarColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.78)
    readonly property color scrimColor: Qt.rgba(qreep.background.r, qreep.background.g, qreep.background.b, 0.62)
    readonly property color cardColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.62)
    readonly property color borderColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.1)
    readonly property color glideColor: Qt.rgba(qreep.primary.r, qreep.primary.g, qreep.primary.b, 0.16)
    readonly property color ringColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.18)
    readonly property color textColor: qreep.on_surface
    readonly property color dimColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.62)
    readonly property color accentColor: qreep.primary
    // Actions you cannot take back wear this while they ask.
    readonly property color askColor: qreep.warningColor
}
