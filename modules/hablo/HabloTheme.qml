import QtQuick

QtObject {
    id: rootHabloTheme

    required property QtObject qreep

    readonly property int panelWidth: 640
    readonly property int panelPadding: 26
    readonly property int panelRadius: 9
    readonly property int screenMargin: 24
    readonly property int sectionSpacing: 16
    readonly property int controlRadius: 6
    readonly property int animationDuration: 120

    // Size and spacing are generous on purpose: this is a spelling game, and
    // cramped letters are the opposite of helping.
    readonly property int wordPixelSize: 44
    readonly property real wordLetterSpacing: 3
    readonly property int wordLineHeight: 62
    readonly property int attemptPixelSize: 20
    readonly property real attemptLetterSpacing: 2
    readonly property int answerSlotHeight: 104
    readonly property int metaPixelSize: 15
    readonly property int bodyPixelSize: 18
    readonly property real bodyLetterSpacing: 0.6
    readonly property int bodyMinHeight: 52
    readonly property int headerPixelSize: 13
    readonly property int hintPixelSize: 12

    readonly property int accentKeySize: 34
    readonly property int accentKeyPixelSize: 17
    readonly property int accentKeySpacing: 5
    readonly property int inputLineHeight: 2
    readonly property int languageButtonWidth: 38
    readonly property int languageButtonHeight: 24

    // More than 50% opaque for the qreep-blurred- Hyprland rule.
    readonly property real panelOpacity: 0.82
    readonly property color panelColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, panelOpacity)
    readonly property color hoverColor: Qt.rgba(qreep.surfaceContainerHigh.r, qreep.surfaceContainerHigh.g, qreep.surfaceContainerHigh.b, 0.72)
    readonly property color primaryTextColor: qreep.on_surface
    readonly property color secondaryTextColor: qreep.on_surface_variant
    readonly property color accentColor: qreep.primary
    readonly property color borderColor: qreep.outline
    readonly property color correctColor: qreep.successColor
    readonly property color nearColor: qreep.warningColor
    readonly property color wrongColor: qreep.error
}
