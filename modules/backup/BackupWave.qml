import QtQuick
import QtQuick.Shapes

// Four weeks of backups as beads on a wave, oldest on the left, today on the right.
// Full: a backup, in the home NAS's colour or the Atlas share's (the page's legend). Hollow: a skipped
// run (no target in reach). Red: a failure. A small faint dot: the timer never ran
// (machine off). A day whose size is known grows with what it added.
Item {
    id: rootBackupWave

    required property QtObject bt
    // [{ day: "2026-12-22", result: "done" | "skipped" | "failed" | "running" | "none" }]
    required property var days
    // The day under the mouse, or null.
    property var hovered: null
    // The day chosen with the arrows or a click, or -1: then the page shows the last backup.
    property int selected: -1
    // 0..1: how much of the line is drawn. The page's entrance drives it.
    property real reveal: 1

    implicitHeight: bt.waveHeight

    // The biggest known day in view sets the scale; square root, so a big day does not drown the rest.
    readonly property real biggest: days.reduce((most, day) => Math.max(most, Number(day.added || 0)), 0)

    function growth(added) {
        if (!(added > 0) || !(biggest > 0))
            return 1;
        return 1 + (bt.beadGrowth - 1) * Math.sqrt(added / biggest);
    }

    function pointAt(position) {
        const count = Math.max(1, days.length - 1);
        const margin = bt.beadTodaySize;
        const share = position / count;

        return Qt.point(margin + share * (width - margin * 2), height / 2 - bt.waveAmplitude * Math.sin(share * bt.waveTurns * 2 * Math.PI));
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: rootBackupWave.bt.trackColor
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathPolyline {
                path: {
                    const points = [];
                    const last = Math.max(1, rootBackupWave.days.length - 1);
                    const steps = 120;

                    for (let step = 0; step <= Math.round(steps * rootBackupWave.reveal); step++)
                        points.push(rootBackupWave.pointAt(step / steps * last));
                    return rootBackupWave.width > 0 && points.length > 1 ? points : [];
                }
            }
        }
    }

    Repeater {
        model: rootBackupWave.days

        Item {
            id: bead

            required property var modelData
            required property int index

            readonly property bool today: index === rootBackupWave.days.length - 1
            readonly property bool none: modelData.result === "none"
            readonly property bool hollow: modelData.result === "skipped"
            readonly property point at: rootBackupWave.pointAt(index)
            readonly property real base: none ? rootBackupWave.bt.beadSize / 2.5 : today ? rootBackupWave.bt.beadTodaySize : rootBackupWave.bt.beadSize
            readonly property real size: base * rootBackupWave.growth(modelData.added)
            readonly property color tone: rootBackupWave.bt.dayColor(modelData)
            // 0 until the line reaches this bead, then pops past 1 and settles.
            readonly property real arrived: {
                const t = Math.max(0, Math.min(1, rootBackupWave.reveal * Math.max(1, rootBackupWave.days.length - 1) - index + 1));
                return 1 + 2.4 * Math.pow(t - 1, 3) + 1.4 * Math.pow(t - 1, 2);
            }

            x: at.x - width / 2
            y: at.y - height / 2
            width: rootBackupWave.bt.beadTodaySize * 2
            height: width
            scale: arrived
            visible: arrived > 0.01

            // Today wears a halo, like the step you are at in QuestLog.
            Rectangle {
                visible: bead.today && !bead.none
                anchors.centerIn: parent
                width: bead.size * 2.1
                height: width
                radius: width / 2
                color: Qt.alpha(bead.tone, 0.22)
            }

            // The chosen day wears a ring.
            Rectangle {
                visible: bead.index === rootBackupWave.selected
                anchors.centerIn: parent
                width: bead.size + 12
                height: width
                radius: width / 2
                color: "transparent"
                border.width: 2
                border.color: rootBackupWave.bt.textColor
            }

            Rectangle {
                anchors.centerIn: parent
                width: bead.size * (mouse.containsMouse || bead.index === rootBackupWave.selected ? 1.35 : 1)
                height: width
                radius: width / 2
                color: bead.hollow ? rootBackupWave.bt.hollowColor : bead.tone
                border.width: bead.hollow ? 2.5 : 0
                border.color: bead.tone

                Behavior on width {
                    NumberAnimation {
                        duration: 140
                        easing.type: Easing.OutCubic
                    }
                }
            }

            MouseArea {
                id: mouse

                anchors.centerIn: parent
                width: rootBackupWave.bt.beadTodaySize * 1.6
                height: width
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: rootBackupWave.selected = rootBackupWave.selected === bead.index ? -1 : bead.index
                onContainsMouseChanged: {
                    if (containsMouse)
                        rootBackupWave.hovered = bead.modelData;
                    else if (rootBackupWave.hovered === bead.modelData)
                        rootBackupWave.hovered = null;
                }
            }
        }
    }
}
