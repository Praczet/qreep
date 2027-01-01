import QtQuick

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
    readonly property color paneRimColor: Qt.alpha(qreep.on_surface, 0.11)

    // The help, on the page's own blur.
    readonly property color glassTopColor: Qt.alpha(qreep.on_surface, 0.13)
    readonly property color glassBottomColor: Qt.alpha(qreep.on_surface, 0.05)
    readonly property color glassRimColor: Qt.alpha(qreep.on_surface, 0.16)

    // A found word: dark on the colour of its branch.
    readonly property color markTextColor: qreep.background
    readonly property color finderColor: Qt.alpha(qreep.background, 0.82)
    readonly property color commentColor: Qt.tint(qreep.on_surface, Qt.alpha(qreep.background, 0.42))

    // The colours a file can name in a hint. The reader knows the same names: COLOURS in
    // tools/bymymind/bymymind.
    readonly property var hues: ({ red: 0, orange: 0.07, yellow: 0.14, green: 0.33, teal: 0.48, blue: 0.6, purple: 0.74, pink: 0.9 })

    // Strings and numbers: a step along the wheel from the keywords.
    function besideColor(hue) {
        return Qt.hsva((hue.hsvHue + 0.14) % 1, 0.24, 0.9, 1);
    }

    // Neighbours on the colour wheel, starting at the accent: related, and never a rainbow.
    function topicColor(index, count) {
        const start = accentColor.hsvHue < 0 ? 0.55 : accentColor.hsvHue;
        const along = count > 1 ? index / (count - 1) : 0;

        return softly((start + along * 0.3) % 1);
    }

    function namedColor(name) {
        return softly(hues[name]);
    }

    function softly(hue) {
        return Qt.hsva(hue, 0.3, 0.88, 1);
    }
}
