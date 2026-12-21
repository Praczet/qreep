import QtQuick
import QtQuick.Shapes

// A quest as a path: walked steps filled, the current one glowing, the rest still ahead.
Item {
    id: rootQuestLogTrail

    required property QtObject qt
    required property QtObject numbers
    required property var quest

    readonly property int count: quest.steps.length
    readonly property int current: numbers.currentStep(quest)
    readonly property real margin: 26
    readonly property real dotSize: Math.max(8, Math.min(20, (width - margin * 2) / Math.max(1, count) * 0.55))
    readonly property color nowColor: numbers.waits(quest) ? qt.waitingColor : qt.accentColor
    // Draws itself from the left each time another quest is shown.
    property real reveal: 0

    onQuestChanged: revealAnimation.restart()
    Component.onCompleted: revealAnimation.restart()

    NumberAnimation {
        id: revealAnimation

        target: rootQuestLogTrail
        property: "reveal"
        from: 0
        to: 1
        duration: rootQuestLogTrail.qt.trailDuration
        easing.type: Easing.OutCubic
    }

    function line(from, to) {
        const points = [];
        const pieces = 120;

        for (let index = 0; index <= pieces; index++) {
            const along = from + (to - from) * index / pieces;
            const point = numbers.trailPoint(along * (count - 1), count, width, height, margin);

            points.push(Qt.point(point.x, point.y));
        }
        return points;
    }

    Item {
        width: parent.width * rootQuestLogTrail.reveal
        height: parent.height
        clip: true

        Shape {
            visible: rootQuestLogTrail.count > 1
            width: rootQuestLogTrail.width
            height: rootQuestLogTrail.height
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: rootQuestLogTrail.qt.trackColor
                strokeWidth: 3
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathPolyline {
                    path: rootQuestLogTrail.count > 1 ? rootQuestLogTrail.line(0, 1) : []
                }
            }

            ShapePath {
                strokeColor: Qt.alpha(rootQuestLogTrail.qt.doneColor, 0.8)
                strokeWidth: 3
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathPolyline {
                    path: rootQuestLogTrail.count > 1 ? rootQuestLogTrail.line(0, rootQuestLogTrail.current < 0 ? 1 : rootQuestLogTrail.current / (rootQuestLogTrail.count - 1)) : []
                }
            }
        }
    }

    Repeater {
        model: rootQuestLogTrail.quest.steps

        Item {
            id: dot

            required property var modelData
            required property int index

            readonly property var point: rootQuestLogTrail.numbers.trailPoint(index, rootQuestLogTrail.count, rootQuestLogTrail.width, rootQuestLogTrail.height, rootQuestLogTrail.margin)
            readonly property bool current: index === rootQuestLogTrail.current
            readonly property bool walked: modelData.status === "done"
            readonly property color tone: modelData.status === "blocked" ? rootQuestLogTrail.qt.waitingColor : current ? rootQuestLogTrail.nowColor : walked ? rootQuestLogTrail.qt.doneColor : rootQuestLogTrail.qt.dimColor

            // The point is not there yet while the dot is being made.
            x: point?.x ?? 0
            y: point?.y ?? 0
            z: current ? 1 : 0
            scale: rootQuestLogTrail.reveal * rootQuestLogTrail.width >= x ? 1 : 0

            Behavior on scale {
                NumberAnimation {
                    duration: 180
                    easing.type: Easing.OutBack
                }
            }

            Rectangle {
                id: glow

                visible: dot.current
                anchors.centerIn: parent
                width: 46
                height: width
                radius: width / 2
                color: dot.tone
                opacity: 0.22

                SequentialAnimation on scale {
                    running: dot.current
                    loops: Animation.Infinite

                    NumberAnimation { from: 0.8; to: 1.25; duration: 1100; easing.type: Easing.InOutSine }
                    NumberAnimation { from: 1.25; to: 0.8; duration: 1100; easing.type: Easing.InOutSine }
                }
            }

            Rectangle {
                anchors.centerIn: parent
                width: dot.current ? Math.max(22, rootQuestLogTrail.dotSize * 1.2) : rootQuestLogTrail.dotSize
                height: width
                radius: width / 2
                color: dot.walked || dot.current ? dot.tone : rootQuestLogTrail.qt.wideCardColor
                border.width: 2
                border.color: dot.tone
            }
        }
    }
}
