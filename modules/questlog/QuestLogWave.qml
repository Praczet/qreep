import QtQuick
import QtQuick.Shapes

// The journal's path, small enough for the bar: a wave that flows past. The step you are
// at stays in the middle, and finishing one moves the whole wave along.
Item {
    id: rootQuestLogWave

    required property QtObject qt
    required property QtObject numbers
    required property var quest
    // Changes when another quest is shown, which is a cut and not a step.
    required property string questKey

    readonly property int count: quest.steps.length
    readonly property int current: numbers.currentStep(quest)
    readonly property int target: current < 0 ? Math.max(0, count - 1) : current
    readonly property color nowColor: current < 0 ? qt.doneColor : quest.steps[current].status === "blocked" ? qt.waitingColor : qt.accentColor
    property real at: target
    property string shownKey: ""

    implicitWidth: qt.waveWidth
    implicitHeight: qt.waveHeight

    onQuestKeyChanged: flow()
    onTargetChanged: flow()
    Component.onCompleted: flow()

    NumberAnimation {
        id: glide

        target: rootQuestLogWave
        property: "at"
        duration: rootQuestLogWave.qt.waveDuration
        easing.type: Easing.InOutSine
    }

    // Evaluated later, when both the key and the step are the new ones.
    function flow() {
        Qt.callLater(() => {
            glide.stop();
            if (shownKey === questKey) {
                glide.to = target;
                glide.start();
            } else {
                shownKey = questKey;
                at = target;
            }
        });
    }

    function points(from, to) {
        return numbers.wave(from, to, at, qt.waveSpacing, width, height, qt.waveMargin).map(point => Qt.point(point.x, point.y));
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: rootQuestLogWave.qt.trackColor
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathPolyline {
                path: rootQuestLogWave.points(rootQuestLogWave.at, rootQuestLogWave.count - 1)
            }
        }

        ShapePath {
            strokeColor: Qt.alpha(rootQuestLogWave.qt.doneColor, 0.75)
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathPolyline {
                path: rootQuestLogWave.points(0, rootQuestLogWave.at)
            }
        }
    }

    Repeater {
        model: rootQuestLogWave.quest.steps

        Item {
            id: dot

            required property var modelData
            required property int index

            readonly property real distance: Math.abs(index - rootQuestLogWave.at)
            readonly property real nearness: Math.max(0, 1 - distance)
            readonly property var point: rootQuestLogWave.numbers.wavePoint(index, rootQuestLogWave.at, rootQuestLogWave.qt.waveSpacing, rootQuestLogWave.width, rootQuestLogWave.height, rootQuestLogWave.qt.waveMargin)
            readonly property color tone: index === rootQuestLogWave.target ? rootQuestLogWave.nowColor : modelData.status === "done" ? rootQuestLogWave.qt.doneColor : modelData.status === "blocked" ? rootQuestLogWave.qt.waitingColor : rootQuestLogWave.qt.dimColor

            x: point?.x ?? 0
            y: point?.y ?? 0
            visible: opacity > 0
            opacity: Math.max(0, Math.min(1, (rootQuestLogWave.width / 2 - rootQuestLogWave.qt.waveMargin * 0.4) / rootQuestLogWave.qt.waveSpacing + 0.5 - distance))

            Rectangle {
                anchors.centerIn: parent
                width: 18 * dot.nearness
                height: width
                radius: width / 2
                color: Qt.alpha(dot.tone, 0.28)
            }

            Rectangle {
                anchors.centerIn: parent
                width: 6 + 4 * dot.nearness
                height: width
                radius: width / 2
                color: dot.modelData.status === "done" || dot.index === rootQuestLogWave.target ? dot.tone : rootQuestLogWave.qt.waveHollowColor
                border.width: 1.5
                border.color: dot.tone
            }
        }
    }
}
