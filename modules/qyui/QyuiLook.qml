import QtQuick

// The settings window itself. QyuiTheme next door is what other panels borrow for
// the Qy controls, so the window can change its clothes without dressing them too.
QtObject {
    id: rootQyuiLook

    required property QtObject qreep

    // Which frame QyUI uses. Read here, because the cards look different on each.
    readonly property string mode: qreep.config.choice("qyui.mode", "window", ["window", "page"])

    readonly property int pageWidth: 1480
    readonly property int pageHeight: 960
    readonly property int windowWidth: 1240
    readonly property int windowHeight: 860
    readonly property int panelPadding: 24
    readonly property int panelRadius: 14
    readonly property int sectionSpacing: 18
    readonly property int columnSpacing: 18
    readonly property int columnPadding: 12
    readonly property int columnRadius: 24
    readonly property int columnTitleHeight: 40
    readonly property int cardHeight: 40
    readonly property int cardSpacing: 1
    readonly property int cardRadius: 14
    readonly property int cardPadding: 14
    readonly property int cardIconWidth: 34
    readonly property int dotSize: 10
    readonly property int dropMarkerHeight: 3
    readonly property int dragThreshold: 6
    readonly property int dragGhostWidth: 180
    readonly property int detailHeight: 206
    readonly property int bannerHeight: 34
    readonly property int headerHeight: 46
    readonly property int railWidth: 180
    readonly property int railItemHeight: 44
    readonly property int settingRowHeight: 66
    readonly property int settingControlWidth: 170
    readonly property int scheduleLabelWidth: 160
    readonly property int schedulePadding: 20
    readonly property int animationDuration: 160

    // Pieces arriving one after another, see components/QreepEntrance.qml.
    readonly property int enterDuration: 640
    readonly property int exitDuration: 700
    // The highlight: its front edge, and the back edge that follows.
    readonly property real glideSpring: 4.6
    readonly property real glideTailSpring: 2.6
    readonly property real glideDamping: 0.34

    // Shared by the Qy controls in components/.
    readonly property int switchWidth: 38
    readonly property int switchHeight: 22
    readonly property int buttonHeight: 32
    readonly property int buttonPadding: 14
    readonly property int controlRadius: 16
    readonly property int stepperValueWidth: 34
    readonly property int sliderTrackHeight: 4
    readonly property int sliderHandleSize: 14

    readonly property int titlePixelSize: 34
    readonly property int namePixelSize: 28
    readonly property int headingPixelSize: 17
    readonly property int bodyPixelSize: 14
    readonly property int metaPixelSize: 12
    readonly property int iconPixelSize: 18
    readonly property string iconFontFamily: qreep.iconFontFamily
    readonly property string textFontFamily: Qt.application.font.family
    // For commands in text fields, where a quote or a space matters. Same as KIP's.
    readonly property string monoFontFamily: "FiraCode Nerd Font"

    readonly property color panelColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.96)
    readonly property color scrimColor: Qt.rgba(qreep.background.r, qreep.background.g, qreep.background.b, 0.62)
    // A touch lighter than the window, or see-through dark over the wallpaper.
    readonly property color columnColor: mode === "page" ? Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.62) : Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.045)
    readonly property color cardColor: columnColor
    readonly property color controlColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.07)
    readonly property color hoverColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.12)
    readonly property color selectedColor: Qt.rgba(qreep.primary.r, qreep.primary.g, qreep.primary.b, 0.15)
    // Solid: it is dragged across other rows.
    readonly property color ghostColor: qreep.surfaceContainerHighest
    readonly property color bannerColor: Qt.rgba(qreep.error.r, qreep.error.g, qreep.error.b, 0.18)
    readonly property color primaryTextColor: qreep.on_surface
    readonly property color secondaryTextColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.66)
    readonly property color faintTextColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.4)
    readonly property color accentColor: qreep.primary
    readonly property color onAccentColor: qreep.on_primary
    readonly property color errorColor: qreep.error
    readonly property color borderColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.1)

    // Plain argv. Change the editor here.
    readonly property var editCommand: qreep.terminalCommand(["nvim"])
}
