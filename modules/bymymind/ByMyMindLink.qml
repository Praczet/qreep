import QtQuick
import QtQuick.Shapes

// A dotted line from one thing on the map to another, with its words on it. There only while
// you stand on one of its ends.
Item {
    id: rootByMyMindLink

    required property QtObject st
    required property QtObject geometry
    // {x, y, width, height, side, open}, on the map; the arrow points at `to`.
    required property var from
    required property var to
    // Every box a line should not run through.
    required property var boxes
    property color fromHue: st.accentColor
    property color toHue: st.accentColor
    property string say: ""

    readonly property var way: from && to ? geometry.route(boxes, from, to) : null
    readonly property var gap: way && say.length > 0 ? geometry.rest(boxes, way, label.width + 16, label.height + 8) : null

    signal picked

    opacity: 0
    Component.onCompleted: coming.start()

    // The boxes find their places first.
    SequentialAnimation {
        id: coming

        PauseAnimation { duration: 180 }
        NumberAnimation { target: rootByMyMindLink; property: "opacity"; to: 1; duration: 320 }
    }

    Shape {
        visible: rootByMyMindLink.way !== null
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: -1
            fillGradient: LinearGradient {
                x1: rootByMyMindLink.way?.x1 ?? 0
                y1: rootByMyMindLink.way?.y1 ?? 0
                x2: rootByMyMindLink.way?.x2 ?? 1
                y2: rootByMyMindLink.way?.y2 ?? 1

                GradientStop { position: 0; color: rootByMyMindLink.fromHue }
                GradientStop { position: 1; color: rootByMyMindLink.toHue }
            }

            PathSvg {
                path: rootByMyMindLink.way ? rootByMyMindLink.geometry.dots(rootByMyMindLink.way, rootByMyMindLink.gap) : ""
            }
        }
    }

    Text {
        id: label

        visible: rootByMyMindLink.gap !== null
        x: rootByMyMindLink.gap ? rootByMyMindLink.gap.x + 8 : 0
        y: rootByMyMindLink.gap ? rootByMyMindLink.gap.y + 4 : 0
        width: Math.min(measure.implicitWidth + 1, rootByMyMindLink.st.sayWidth)
        text: rootByMyMindLink.say
        textFormat: Text.RichText
        wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignHCenter
        color: Qt.lighter(rootByMyMindLink.toHue, 1.12)
        font.pixelSize: rootByMyMindLink.st.sayPixelSize
        font.italic: true

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: rootByMyMindLink.picked()
        }
    }

    // How long the words are in one line.
    Text {
        id: measure

        visible: false
        text: label.text
        textFormat: Text.RichText
        font: label.font
    }
}
