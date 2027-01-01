import QtQuick
import "../../components"

// Sizes and colours of the page. The buttons are the Qy ones and wear QyuiLook.
QtObject {
    id: rootByMyHeartTheme

    required property QtObject qreep
    readonly property QtObject look: qreep.modules.qyuiLook
    // Ctrl+O is KIP's chooser, so it wears KIP's clothes.
    readonly property QtObject kip: qreep.modules.kip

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
    readonly property int tablePixelSize: 20
    readonly property int columnGap: 34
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
    // bymymind, as KIP draws it.
    readonly property string mapIcon: "󰧑"
    // Code and tables lie on a pane, in the quiet colours of bymymind.
    readonly property string codeFamily: qreep.iconFontFamily
    readonly property int panePaddingX: 18
    readonly property int panePaddingY: 12
    readonly property int paneRadius: 14
    // The round pictures left of a text you read, and the room they get.
    readonly property int pictureSize: 42
    readonly property int pictureGutter: 84
    // The cover of a book, in the same gutter beside its title.
    readonly property int coverSize: 60
    // The day of a journal page, where a book has its cover.
    readonly property int dayPixelSize: 58
    readonly property int taskSize: 15
    readonly property color paneTopColor: Qt.alpha(qreep.on_surface, 0.085)
    readonly property color paneBottomColor: Qt.alpha(qreep.on_surface, 0.035)
    readonly property color paneRimColor: Qt.alpha(qreep.on_surface, 0.11)
    // The table of contents: a rail line, its stations, and how far a side track is.
    readonly property var stationGaps: [62, 42]
    readonly property var stationPixelSizes: [26, 20, 17]
    readonly property int stationWidth: 720
    readonly property int trackGap: 46
    readonly property color stationColor: Qt.tint(Qt.alpha(qreep.background, 1), Qt.alpha(qreep.on_surface, 0.5))
    // An open diagram: QyDiagramView.
    readonly property int glideDuration: 560
    readonly property color paneColor: Qt.alpha(qreep.on_surface, 0.07)
    readonly property color markTextColor: qreep.background
    // Not see-through: arrows end behind a box.
    readonly property color boxColor: Qt.tint(Qt.alpha(qreep.background, 1), Qt.alpha(qreep.on_surface, 0.075))
    readonly property QyHues hues: QyHues {
        accentColor: rootByMyHeartTheme.accentColor
    }
    readonly property color keywordColor: Qt.lighter(topicColor(accentColor.hsvHue, 0.3, 0.88), 1.12)
    readonly property color valueColor: topicColor(accentColor.hsvHue + 0.14, 0.24, 0.9)
    readonly property color commentColor: Qt.tint(qreep.on_surface, Qt.alpha(qreep.background, 0.42))

    function topicColor(hue, saturation, value) {
        return Qt.hsva(accentColor.hsvHue < 0 ? 0.55 : hue % 1, saturation, value, 1);
    }

    readonly property color plantColor: Qt.alpha(qreep.primary, 0.75)
    readonly property color peekColor: qreep.tertiary
    readonly property color errorColor: qreep.error
}
