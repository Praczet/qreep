import QtQuick
import "../../components"

// Sizes and colours of the map.
QtObject {
    id: rootByMyMindTheme

    required property QtObject qreep
    readonly property QtObject look: qreep.modules.qyuiLook
    // Ctrl+O is KIP's chooser, so it wears KIP's clothes.
    readonly property QtObject kip: qreep.modules.kip

    readonly property int enterDuration: 760
    readonly property int exitDuration: 480
    readonly property int growDuration: 520
    readonly property int glideDuration: 640
    readonly property int margin: 90

    // By depth: the title, a topic, a heading below it. Everything else is text.
    readonly property var headingPixelSizes: [36, 23, 18]
    readonly property int textPixelSize: 15
    readonly property int codePixelSize: 13
    readonly property int hintPixelSize: 13
    // What stands on a branch.
    readonly property int sayPixelSize: 14
    readonly property int sayWidth: 210
    readonly property int headingWidth: 340
    readonly property int textWidth: 370
    readonly property string codeFamily: qreep.iconFontFamily

    // A branch is thick where it leaves and thin where it arrives.
    readonly property var branchBase: [0, 8.5, 4.2, 2.4]
    readonly property var branchTip: [0, 3.4, 1.7, 1.1]
    // The frame side they leave from, by the depth of its node: how far from the words, and its shape.
    readonly property var rimMargin: [18, 10]
    readonly property var rimRadius: [30, 14]
    readonly property var rimThickness: [4, 2.6]
    readonly property var rimArm: [70, 26]
    // Branches do not spread wider than this on it.
    readonly property var laneMost: [18, 9]
    readonly property int budSize: 8
    readonly property int beadSize: 22
    readonly property int smallBeadSize: 16
    readonly property int pictureSize: 36
    // The cover beside the title of a book.
    readonly property int coverSize: 68

    readonly property color textColor: qreep.on_surface
    readonly property color dimColor: Qt.alpha(qreep.on_surface, 0.62)
    readonly property color faintColor: Qt.alpha(qreep.on_surface, 0.38)
    readonly property color accentColor: qreep.primary
    readonly property color errorColor: qreep.error

    // A pane for code to lie on.
    readonly property int paneRadius: 14
    readonly property int panePaddingX: 16
    readonly property int panePaddingY: 11
    readonly property color paneTopColor: Qt.alpha(qreep.on_surface, 0.085)
    readonly property color paneBottomColor: Qt.alpha(qreep.on_surface, 0.035)
    // For the code beside an open diagram.
    readonly property color paneColor: Qt.alpha(qreep.on_surface, 0.07)
    readonly property color paneRimColor: Qt.alpha(qreep.on_surface, 0.11)

    // The help, on the page's own blur.
    readonly property color glassTopColor: Qt.alpha(qreep.on_surface, 0.13)
    readonly property color glassBottomColor: Qt.alpha(qreep.on_surface, 0.05)
    readonly property color glassRimColor: Qt.alpha(qreep.on_surface, 0.16)

    // A found word: dark on the colour of its branch.
    readonly property color markTextColor: qreep.background
    readonly property color finderColor: Qt.alpha(qreep.background, 0.82)
    readonly property color commentColor: Qt.tint(qreep.on_surface, Qt.alpha(qreep.background, 0.42))

    // Not see-through: the arrows of a diagram end behind a box.
    readonly property color boxColor: Qt.tint(Qt.alpha(qreep.background, 1), Qt.alpha(qreep.on_surface, 0.075))

    readonly property QyHues hues: QyHues {
        accentColor: rootByMyMindTheme.accentColor
    }

    // Strings and numbers: a step along the wheel from the keywords.
    function besideColor(hue) {
        return Qt.hsva((hue.hsvHue + 0.14) % 1, 0.24, 0.9, 1);
    }

    // Neighbours on the colour wheel, starting at the accent: related, and never a rainbow.
    function topicColor(index, count) {
        return hues.along(count > 1 ? index / (count - 1) : 0, 0.3);
    }
}
