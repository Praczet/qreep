import QtQuick
import QtQuick.Shapes

// The time, in a ring. A countdown fills it once, like the pie in the bar. Counting up
// has no end to fill towards, so there a dot walks round it once a minute.
Item {
    id: rootTimerRing

    required property QtObject tt
    property string timeText
    property string label
    property string caption
    property color tone: tt.accentColor
    // 0..1 for a countdown.
    property real progress: 0
    property bool countingUp: false
    property int elapsedSeconds: 0
    property bool active: false

    // Never wraps, so the dot does not run backwards at the top of a minute.
    readonly property real angle: countingUp ? elapsedSeconds * 6 : Math.max(0, Math.min(1, progress)) * 360
    property real shownAngle: angle

    implicitWidth: tt.ringSize
    implicitHeight: tt.ringSize

    Behavior on shownAngle {
        NumberAnimation {
            duration: 420
            easing.type: Easing.OutCubic
        }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: rootTimerRing.tt.trackColor
            strokeWidth: rootTimerRing.tt.ringStrokeWidth
            fillColor: rootTimerRing.tt.cardColor

            PathAngleArc {
                centerX: rootTimerRing.width / 2
                centerY: rootTimerRing.height / 2
                radiusX: (rootTimerRing.width - rootTimerRing.tt.ringDotSize) / 2
                radiusY: radiusX
                startAngle: -90
                sweepAngle: 360
            }
        }

        ShapePath {
            strokeColor: rootTimerRing.active && !rootTimerRing.countingUp ? rootTimerRing.tone : "transparent"
            strokeWidth: rootTimerRing.tt.ringStrokeWidth
            capStyle: ShapePath.RoundCap
            fillColor: "transparent"

            PathAngleArc {
                centerX: rootTimerRing.width / 2
                centerY: rootTimerRing.height / 2
                radiusX: (rootTimerRing.width - rootTimerRing.tt.ringDotSize) / 2
                radiusY: radiusX
                startAngle: -90
                sweepAngle: Math.min(360, rootTimerRing.shownAngle)
            }
        }
    }

    Item {
        anchors.fill: parent
        visible: rootTimerRing.active
        rotation: rootTimerRing.shownAngle

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: rootTimerRing.tt.ringDotSize
            height: width
            radius: width / 2
            color: rootTimerRing.tone
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: 4

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: rootTimerRing.timeText
            color: rootTimerRing.active ? rootTimerRing.tt.textColor : rootTimerRing.tt.dimColor
            // Hours need the room.
            font.pixelSize: rootTimerRing.timeText.length > 5 ? rootTimerRing.tt.displayPixelSize * 0.76 : rootTimerRing.tt.displayPixelSize
            font.weight: Font.Light
            // Digits of one width, or the number jitters every second.
            font.features: ({ "tnum": 1 })
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: text.length > 0
            width: Math.min(implicitWidth, rootTimerRing.width * 0.7)
            text: rootTimerRing.label
            textFormat: Text.PlainText
            color: rootTimerRing.tt.textColor
            font.pixelSize: rootTimerRing.tt.labelPixelSize
            elide: Text.ElideRight
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: rootTimerRing.caption
            color: rootTimerRing.active && rootTimerRing.tone !== rootTimerRing.tt.accentColor ? rootTimerRing.tone : rootTimerRing.tt.dimColor
            font.pixelSize: rootTimerRing.tt.captionPixelSize
        }
    }
}
