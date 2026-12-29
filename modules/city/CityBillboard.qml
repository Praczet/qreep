import QtQuick
import QtQuick.Shapes

// GovTube's billboard, as it hangs in Sector 84 (screen-wall-1 in wildpaper's
// sector-84.svg), on one of the four screens. The measures and the paths are the
// scene's. The news is typed out. Without a broadcast the tube has no signal.
CityTube {
    id: rootCityBillboard

    // CityText.broadcast(): { banner, header, headline, sub, foot, smiling, hacked }
    property var show: null

    readonly property string banner: show ? show.banner : ""
    readonly property string headline: show ? show.headline : ""
    readonly property string sub: show ? show.sub : ""
    // How many letters of the news are out, the headline first.
    property real typed: 0
    readonly property int out: Math.floor(typed)

    readonly property bool hacked: show !== null && show.hacked
    // How far off the ghosts of a hacked line are.
    property real shake: 1.6

    live: show !== null
    taken: ct.ai && !hacked
    tone: hacked ? ct.hackedColor : ct.textColor
    glow: hacked ? ct.hackedColor : ct.tubeColor
    color: hacked ? Qt.tint(ct.cardColor, Qt.alpha(ct.hackedColor, 0.12)) : ct.cardColor
    edge: tone
    farEdge: hacked ? tone : ct.accentColor
    border.color: hacked || ct.crt && live ? tone : ct.borderColor

    Timer {
        interval: 170
        repeat: true
        running: rootCityBillboard.visible && rootCityBillboard.hacked
        onTriggered: rootCityBillboard.shake = Math.random() < 0.12 ? 5 : 1.2 + Math.random() * 0.9
    }

    onHeadlineChanged: Qt.callLater(type)
    onSubChanged: Qt.callLater(type)
    Component.onCompleted: type()

    component Line: Shape {
        id: line

        property string d
        property bool filled: false
        property real thickness: 2.59

        width: 276
        height: 296
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: line.filled ? -1 : line.thickness
            strokeColor: rootCityBillboard.tone
            fillColor: line.filled ? rootCityBillboard.tone : "transparent"
            capStyle: ShapePath.RoundCap

            PathSvg {
                path: line.d
            }
        }
    }

    component Words: Text {
        property bool plain: false
        property real size: 20

        color: rootCityBillboard.tone
        textFormat: Text.PlainText
        horizontalAlignment: Text.AlignHCenter
        font.family: plain ? "Nimbus Sans" : "Nimbus Sans Narrow"
        font.weight: plain ? Font.Normal : Font.Bold
        font.pixelSize: size * rootCityBillboard.k
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: 6
    }

    // GOVTUBE, down the side; TRUTH when somebody else has the screen.
    Repeater {
        model: Array.from(rootCityBillboard.banner)

        Words {
            required property string modelData
            required property int index

            width: 50 * rootCityBillboard.k
            height: 38 * rootCityBillboard.k
            y: (11 + 38 * index) * rootCityBillboard.k
            verticalAlignment: Text.AlignVCenter
            text: modelData
            size: 28
        }
    }

    Words {
        x: 52 * rootCityBillboard.k
        y: 8 * rootCityBillboard.k
        width: 172 * rootCityBillboard.k
        horizontalAlignment: Text.AlignLeft
        text: rootCityBillboard.show ? rootCityBillboard.show.header : ""
        plain: true
        size: 9.3
        opacity: 0.8
    }

    // The winged globe.
    Item {
        id: emblem

        readonly property bool smiling: rootCityBillboard.show !== null && rootCityBillboard.show.smiling

        scale: rootCityBillboard.k
        transformOrigin: Item.TopLeft

        Item {
            visible: !emblem.smiling && !rootCityBillboard.hacked

            Line {
                filled: true
                d: "M101.7 108L36.2 92.1L58.4 113.2L101 122.1ZM102.5 125.8L52.9 116.2L73.2 135.4L115.1 143.6ZM174.3 108L239.8 92.1L217.6 113.2L175 122.1ZM173.5 125.8L223.1 116.2L202.8 135.4L160.9 143.6ZM126.9 74.7L138 67.3L149.1 74.7ZM130.6 149.5L145.4 149.5L149.5 156.1L138 176.1L126.5 156.1Z"
            }

            Line {
                d: "M101 112.5A37 37 0 1 1 175 112.5A37 37 0 1 1 101 112.5M122.1 112.5A15.9 37 0 1 1 153.9 112.5A15.9 37 0 1 1 122.1 112.5M105.1 95.8H170.9M101 112.5H175M105.1 129.1H170.9"
            }
        }

        CityUnclaimed {
            visible: rootCityBillboard.hacked
            x: 138
            y: 112.5
            tone: rootCityBillboard.tone
        }

        // During Mandatory Happiness.
        Item {
            visible: emblem.smiling

            Line {
                thickness: 4.06
                d: "M80 112.5A58 58 0 1 1 196 112.5A58 58 0 1 1 80 112.5M102 119.4Q138 129.9 174 119.4Q164.7 154.2 138 155.4Q111.3 154.2 102 119.4Z"
            }

            Line {
                thickness: 2.03
                d: "M113.6 122.4V145.2M121.8 123.5V150.9M129.9 124.2V154.3M138 124.4V155.4M146.1 124.2V154.3M154.2 123.5V150.9M162.4 122.4V145.2M107.3 137.4Q138 144.4 168.7 137.4"
            }

            Line {
                filled: true
                d: "M112.5 97.4A5.8 9.9 0 1 1 124.1 97.4A5.8 9.9 0 1 1 112.5 97.4M151.9 97.4A5.8 9.9 0 1 1 163.5 97.4A5.8 9.9 0 1 1 151.9 97.4"
            }
        }

        // A stolen screen does not hold its picture.
        SequentialAnimation on x {
            running: rootCityBillboard.visible && rootCityBillboard.hacked
            loops: Animation.Infinite
            alwaysRunToEnd: true

            NumberAnimation {
                to: 14
                duration: 40
            }

            NumberAnimation {
                to: -9
                duration: 50
            }

            NumberAnimation {
                to: 0
                duration: 40
            }

            PauseAnimation {
                duration: 1300
            }
        }
    }

    Rectangle {
        x: 52 * rootCityBillboard.k
        y: 192 * rootCityBillboard.k
        width: 172 * rootCityBillboard.k
        height: 1.2 * rootCityBillboard.k
        color: rootCityBillboard.tone
    }

    Column {
        x: 52 * rootCityBillboard.k
        y: (194 + (62 - height / rootCityBillboard.k) / 2) * rootCityBillboard.k
        width: 172 * rootCityBillboard.k
        spacing: 0

        // The news; when hacked with its two ghosts behind it.
        Item {
            width: parent.width
            height: news.height

            Repeater {
                model: rootCityBillboard.hacked ? [-1, 1] : []

                Words {
                    required property int modelData

                    x: modelData * rootCityBillboard.shake * rootCityBillboard.k
                    width: news.width
                    color: modelData < 0 ? rootCityBillboard.ct.ghostColor : rootCityBillboard.ct.otherGhostColor
                    textFormat: Text.StyledText
                    text: news.text
                    size: news.size
                    lineHeightMode: Text.FixedHeight
                    lineHeight: news.lineHeight
                }
            }

            Words {
                id: news

                width: parent.width
                textFormat: Text.StyledText
                text: rootCityBillboard.lit(rootCityBillboard.headline, rootCityBillboard.out)
                size: lineCount > 2 ? 16 : 20
                lineHeightMode: Text.FixedHeight
                lineHeight: (lineCount > 2 ? 18.5 : 20) * rootCityBillboard.k
            }
        }

        Words {
            visible: rootCityBillboard.sub.length > 0
            width: parent.width
            textFormat: Text.StyledText
            text: rootCityBillboard.lit(rootCityBillboard.sub, rootCityBillboard.out - rootCityBillboard.headline.length)
            plain: true
            size: 13.5
            opacity: 0.85
        }
    }

    Rectangle {
        visible: foot.text.length > 0
        x: 52 * rootCityBillboard.k
        y: 258 * rootCityBillboard.k
        width: 172 * rootCityBillboard.k
        height: 26 * rootCityBillboard.k
        color: "transparent"
        border.width: 1.2 * rootCityBillboard.k
        border.color: rootCityBillboard.tone

        Words {
            id: foot

            anchors.centerIn: parent
            width: parent.width - 12 * rootCityBillboard.k
            text: rootCityBillboard.show ? rootCityBillboard.show.foot : ""
            size: 13
        }
    }

    NumberAnimation {
        id: typing

        target: rootCityBillboard
        property: "typed"
        from: 0
        to: rootCityBillboard.headline.length + rootCityBillboard.sub.length
        duration: to * 45
    }

    function type() {
        typing.restart();
    }

    // What is not typed yet is there but unseen, so that nothing moves while it types.
    function lit(text, count) {
        const at = Math.max(0, Math.min(text.length, count));
        const plain = part => part.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/\n/g, "<br>");

        return plain(text.slice(0, at)) + "<font color=\"#00000000\">" + plain(text.slice(at)) + "</font>";
    }
}
