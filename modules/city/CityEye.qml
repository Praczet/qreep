import QtQuick
import QtQuick.Shapes

// The eye of the AI: looks at the mouse, and blinks. 180 x 100 times `k`, or `wide` times
// as wide with the same iris. In the middle of its parent, higher when it says something.
Item {
    id: rootCityEye

    required property color tone
    required property real k
    property string says
    // The mouse, in the coordinates of the window.
    property point gaze
    property int blinkTime: 4000
    property real wide: 1
    readonly property real level: says.length > 0 ? 0.42 : 0.5
    property real lid: 1

    readonly property point look: {
        const here = rootCityEye.mapToItem(null, width / 2, height * level);
        const x = gaze.x - here.x;
        const y = gaze.y - here.y;
        const far = Math.max(1, Math.hypot(x, y));
        const reach = Math.min(1, far / 260);

        return Qt.point(x / far * reach * 34 * wide, y / far * reach * 13);
    }

    anchors.fill: parent

    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * rootCityEye.level - height / 2
        width: 180 * rootCityEye.wide * rootCityEye.k
        height: 100 * rootCityEye.k

        transform: Scale {
            origin.y: 50 * rootCityEye.k
            yScale: rootCityEye.lid
        }

        Shape {
            scale: rootCityEye.k
            transformOrigin: Item.TopLeft
            width: 180 * rootCityEye.wide
            height: 100
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: rootCityEye.tone
                strokeWidth: 4
                fillColor: "transparent"
                joinStyle: ShapePath.RoundJoin

                PathSvg {
                    path: `M4 50Q${90 * rootCityEye.wide} -42 ${180 * rootCityEye.wide - 4} 50Q${90 * rootCityEye.wide} 142 4 50Z`
                }
            }
        }

        Rectangle {
            x: (90 * rootCityEye.wide + rootCityEye.look.x) * rootCityEye.k - width / 2
            y: (50 + rootCityEye.look.y) * rootCityEye.k - height / 2
            width: 48 * rootCityEye.k
            height: width
            radius: width / 2
            color: "transparent"
            border.width: 4 * rootCityEye.k
            border.color: rootCityEye.tone

            Rectangle {
                anchors.centerIn: parent
                width: 20 * rootCityEye.k
                height: width
                radius: width / 2
                color: rootCityEye.tone
            }

            Behavior on x {
                SmoothedAnimation {
                    velocity: 160 * rootCityEye.k * rootCityEye.wide
                }
            }

            Behavior on y {
                SmoothedAnimation {
                    velocity: 160 * rootCityEye.k * rootCityEye.wide
                }
            }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 212 * rootCityEye.k
        text: rootCityEye.says
        color: rootCityEye.tone
        font.family: "Nimbus Sans Narrow"
        font.weight: Font.Bold
        font.pixelSize: 24 * rootCityEye.k
    }

    SequentialAnimation on lid {
        running: rootCityEye.visible
        loops: Animation.Infinite

        PauseAnimation {
            duration: rootCityEye.blinkTime
        }

        NumberAnimation {
            to: 0.05
            duration: 80
        }

        NumberAnimation {
            to: 1
            duration: 130
        }
    }
}
