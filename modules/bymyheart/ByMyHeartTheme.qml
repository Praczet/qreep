import QtQuick

// Sizes and colours of the page. The buttons are the Qy ones and wear QyuiLook.
QtObject {
    id: rootByMyHeartTheme

    required property QtObject qreep
    readonly property QtObject look: qreep.modules.qyuiLook

    readonly property int pageWidth: 1180
    readonly property int pageHeight: 1120
    readonly property int pageMargin: 48
    readonly property int enterDuration: 760
    readonly property int exitDuration: 700

    readonly property int titlePixelSize: 34
    readonly property int textPixelSize: 30
    readonly property int smallTextPixelSize: 24
    // A longer passage gets the smaller size, so it stays on one screen.
    readonly property int longPassage: 95
    readonly property real lineHeight: 1.7
    // A file to read: headings by level, and code.
    readonly property var headingPixelSizes: [36, 32, 27]
    readonly property int codePixelSize: 17
    // The drum: paper between two passages, what stays round for a tall one, and a turn.
    readonly property int passageGap: 34
    readonly property int drumEdge: 120
    readonly property int drumRadius: 150
    readonly property int turnDuration: 760
    readonly property int waveWidth: 560
    readonly property int waveHeight: 54
    readonly property int radius: 28
    readonly property int dissolveDuration: 420

    readonly property color cardColor: Qt.alpha(qreep.surface, 0.62)
    readonly property color glassTopColor: Qt.alpha(qreep.on_surface, 0.13)
    readonly property color glassBottomColor: Qt.alpha(qreep.on_surface, 0.05)
    readonly property color glassRimColor: Qt.alpha(qreep.on_surface, 0.16)
    readonly property color textColor: qreep.on_surface
    readonly property color dimColor: Qt.alpha(qreep.on_surface, 0.62)
    readonly property color faintColor: Qt.alpha(qreep.on_surface, 0.38)
    readonly property color gapColor: Qt.alpha(qreep.on_surface, 0.2)
    readonly property color accentColor: qreep.primary
    readonly property color codeColor: Qt.alpha(qreep.on_surface, 0.78)
    readonly property color plantColor: Qt.alpha(qreep.primary, 0.75)
    readonly property color peekColor: qreep.tertiary
    readonly property color errorColor: qreep.error
}
