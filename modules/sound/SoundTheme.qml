import QtQuick

QtObject {
    id: rootSoundTheme

    required property QtObject qreep

    // Picker: same small centred shape as the record and screenshot dialogs.
    readonly property int panelWidth: 420
    readonly property int panelPadding: 18
    readonly property int panelRadius: 9
    readonly property int screenMargin: 24
    readonly property int sectionSpacing: 14
    readonly property int rowSpacing: 4
    readonly property int rowHeight: 38
    readonly property int rowPadding: 10
    readonly property int iconSize: 22
    readonly property int controlRadius: 6
    readonly property int sectionPixelSize: 12
    readonly property int bodyPixelSize: 13
    readonly property int metaPixelSize: 11
    readonly property int animationDuration: 120
    // The current device: a filled check-circle, big enough to find at a glance.
    readonly property string activeMarkIcon: "󰗠"
    readonly property int activeMarkPixelSize: 18

    // See-through enough for the Hyprland blur behind it to show, like the
    // Clipboard and Places cards. The rest of the layer is fully transparent,
    // so the rule's ignore_alpha keeps the blur to the card.
    readonly property real panelOpacity: 0.75
    readonly property color panelColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, panelOpacity)
    readonly property color selectedColor: Qt.rgba(qreep.primary.r, qreep.primary.g, qreep.primary.b, 0.2)
    readonly property color hoverColor: Qt.rgba(qreep.surfaceContainerHigh.r, qreep.surfaceContainerHigh.g, qreep.surfaceContainerHigh.b, 0.72)
    readonly property color primaryTextColor: qreep.on_surface
    readonly property color secondaryTextColor: qreep.on_surface_variant
    readonly property color accentColor: qreep.primary
    readonly property color borderColor: qreep.outline
    readonly property color focusBorderColor: qreep.primary
}
