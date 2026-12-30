import QtQuick

QtObject {
    id: rootRecordTheme

    required property QtObject qreep

    // Panel: same small keyboard-first shape as the screenshot dialog.
    readonly property int panelWidth: 470
    readonly property int panelPadding: 20
    readonly property int panelRadius: 9
    readonly property int screenMargin: 24
    readonly property int sectionSpacing: 16
    readonly property int rowSpacing: 12
    readonly property int labelWidth: 58
    readonly property int fieldHeight: 38
    readonly property int modeButtonWidth: 174
    readonly property int audioButtonWidth: 112
    readonly property int buttonWidth: 88
    readonly property int buttonHeight: 36
    readonly property int controlRadius: 6
    readonly property int titlePixelSize: 18
    readonly property int bodyPixelSize: 13
    readonly property int metaPixelSize: 11
    readonly property int animationDuration: 120
    // The panel must unmap before slurp takes over the screen, like the screenshot dialog.
    readonly property int launchDelay: 90

    // Pill: the breathing dot and the elapsed time beside it.
    readonly property int dotDiameter: 10
    readonly property int pillContentSpacing: 8
    // One slow breath, not a strobe light. Two seconds in, two out.
    readonly property int dotBreathDuration: 2000
    readonly property real dotBreathScale: 1.25
    readonly property real dotOpacityFloor: 0.45
    readonly property int timePixelSize: 12

    // Hover card on the bar pill.
    readonly property int tooltipWidth: 280
    readonly property int tooltipNumberPixelSize: 26
    readonly property int tooltipBodyPixelSize: 13
    readonly property int tooltipSmallPixelSize: 11
    readonly property color tooltipTextColor: qreep.on_surface
    readonly property color tooltipDimColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.66)
    readonly property color tooltipFaintColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.4)

    readonly property real panelOpacity: 0.94
    readonly property color panelColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, panelOpacity)
    readonly property color controlColor: Qt.rgba(qreep.surfaceContainerHighest.r, qreep.surfaceContainerHighest.g, qreep.surfaceContainerHighest.b, 0.82)
    readonly property color selectedColor: Qt.rgba(qreep.primary.r, qreep.primary.g, qreep.primary.b, 0.2)
    readonly property color hoverColor: Qt.rgba(qreep.surfaceContainerHigh.r, qreep.surfaceContainerHigh.g, qreep.surfaceContainerHigh.b, 0.72)
    readonly property color primaryTextColor: qreep.on_surface
    readonly property color secondaryTextColor: qreep.on_surface_variant
    readonly property color accentColor: qreep.primary
    readonly property color borderColor: qreep.outline
    readonly property color focusBorderColor: qreep.primary
    readonly property color recordingColor: qreep.error
}
