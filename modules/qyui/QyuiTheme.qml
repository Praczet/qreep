import QtQuick

QtObject {
    id: rootQyuiTheme

    required property QtObject qreep

    readonly property int windowWidth: 1240
    readonly property int windowHeight: 860
    readonly property int panelPadding: 18
    readonly property int panelRadius: 14
    readonly property int sectionSpacing: 14
    readonly property int columnSpacing: 12
    readonly property int columnPadding: 10
    readonly property int columnRadius: 10
    readonly property int columnTitleHeight: 26
    readonly property int cardHeight: 46
    readonly property int cardSpacing: 5
    readonly property int cardRadius: 8
    readonly property int cardPadding: 10
    readonly property int cardIconWidth: 26
    readonly property int dropMarkerHeight: 3
    readonly property int dragThreshold: 6
    readonly property int dragGhostWidth: 180
    readonly property int detailHeight: 100
    readonly property int bannerHeight: 34
    readonly property int railWidth: 170
    readonly property int railItemHeight: 38
    readonly property int settingRowHeight: 60
    readonly property int settingControlWidth: 170
    readonly property int scheduleLabelWidth: 160
    readonly property int animationDuration: 120

    // Shared by the Qy controls in components/.
    readonly property int switchWidth: 38
    readonly property int switchHeight: 22
    readonly property int buttonHeight: 32
    readonly property int buttonPadding: 12
    readonly property int controlRadius: 8
    readonly property int stepperValueWidth: 34
    readonly property int sliderTrackHeight: 4
    readonly property int sliderHandleSize: 14

    readonly property int titlePixelSize: 19
    readonly property int bodyPixelSize: 13
    readonly property int metaPixelSize: 11
    readonly property int iconPixelSize: 18
    readonly property string iconFontFamily: qreep.iconFontFamily
    // For commands in text fields, where a quote or a space matters. Same as KIP's.
    readonly property string monoFontFamily: "FiraCode Nerd Font"

    readonly property color panelColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.96)
    readonly property color columnColor: Qt.rgba(qreep.surfaceContainer.r, qreep.surfaceContainer.g, qreep.surfaceContainer.b, 0.72)
    readonly property color cardColor: Qt.rgba(qreep.surfaceContainerHigh.r, qreep.surfaceContainerHigh.g, qreep.surfaceContainerHigh.b, 0.72)
    readonly property color controlColor: Qt.rgba(qreep.surfaceContainerHighest.r, qreep.surfaceContainerHighest.g, qreep.surfaceContainerHighest.b, 0.78)
    readonly property color hoverColor: Qt.rgba(qreep.surfaceContainerHigh.r, qreep.surfaceContainerHigh.g, qreep.surfaceContainerHigh.b, 0.98)
    readonly property color selectedColor: Qt.rgba(qreep.primary.r, qreep.primary.g, qreep.primary.b, 0.18)
    readonly property color bannerColor: Qt.rgba(qreep.error.r, qreep.error.g, qreep.error.b, 0.18)
    readonly property color primaryTextColor: qreep.on_surface
    readonly property color secondaryTextColor: qreep.on_surface_variant
    readonly property color accentColor: qreep.primary
    readonly property color onAccentColor: qreep.on_primary
    readonly property color errorColor: qreep.error
    readonly property color borderColor: qreep.outline

    // Plain argv. Change the editor here.
    readonly property var editCommand: qreep.terminalCommand(["nvim"])
}
