import QtQuick
import "../../components"

// Sizes and colours of the page. The diagram itself is components/QyDiagram.qml.
QtObject {
    id: rootByMySoulTheme

    required property QtObject qreep
    readonly property QtObject look: qreep.modules.qyuiLook

    readonly property int enterDuration: 760
    readonly property int exitDuration: 480
    readonly property int glideDuration: 560
    readonly property int margin: 90
    readonly property int headRoom: 96
    // Between two boxes of the contents.
    readonly property int atlasGap: 74

    readonly property int titlePixelSize: 34
    readonly property int hintPixelSize: 13
    readonly property int codePixelSize: 14
    readonly property string codeFamily: qreep.iconFontFamily

    readonly property color textColor: qreep.on_surface
    readonly property color dimColor: Qt.alpha(qreep.on_surface, 0.62)
    readonly property color faintColor: Qt.alpha(qreep.on_surface, 0.38)
    readonly property color accentColor: qreep.primary
    readonly property color errorColor: qreep.error
    readonly property color markTextColor: qreep.background
    // Not see-through: arrows end behind a box.
    readonly property color boxColor: Qt.tint(Qt.alpha(qreep.background, 1), Qt.alpha(qreep.on_surface, 0.075))
    readonly property QyHues hues: QyHues {
        accentColor: rootByMySoulTheme.accentColor
    }

    // The code lies on a pane, and so does the help.
    readonly property color paneColor: Qt.alpha(qreep.on_surface, 0.07)
    readonly property color paneRimColor: Qt.alpha(qreep.on_surface, 0.11)
    readonly property color glassTopColor: Qt.alpha(qreep.on_surface, 0.13)
    readonly property color glassBottomColor: Qt.alpha(qreep.on_surface, 0.05)
    readonly property color glassRimColor: Qt.alpha(qreep.on_surface, 0.16)
}
