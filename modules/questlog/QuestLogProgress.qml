import QtQuick

Item {
    id: rootQuestLogProgress

    required property QtObject theme
    required property int completed
    required property int total
    property bool compact: false

    implicitWidth: compact ? 44 : 78
    implicitHeight: implicitWidth
    Accessible.name: completed + " of " + total + " steps done"

    Canvas {
        id: ring

        anchors.fill: parent
        property color filled: rootQuestLogProgress.theme.primary
        property color track: rootQuestLogProgress.theme.surfaceContainerHighest
        onFilledChanged: requestPaint()
        onTrackChanged: requestPaint()
        Connections {
            target: rootQuestLogProgress
            function onCompletedChanged() { ring.requestPaint(); }
            function onTotalChanged() { ring.requestPaint(); }
        }
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            const radius = Math.min(width, height) / 2 - 4;
            const segments = Math.max(1, Math.min(24, rootQuestLogProgress.total));
            const filledSegments = rootQuestLogProgress.total
                ? Math.floor(rootQuestLogProgress.completed * segments / rootQuestLogProgress.total) : 0;
            const arc = 2 * Math.PI / segments;
            const gap = segments > 1 ? Math.min(0.10, arc / 3) : 0;
            ctx.lineWidth = rootQuestLogProgress.compact ? 3 : 5;
            for (let index = 0; index < segments; index++) {
                const start = -Math.PI / 2 + arc * index;
                ctx.beginPath();
                ctx.strokeStyle = index < filledSegments ? filled : track;
                ctx.arc(width / 2, height / 2, radius, start + gap / 2, start + arc - gap / 2);
                ctx.stroke();
            }
        }
    }

    Column {
        anchors.centerIn: parent
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: rootQuestLogProgress.total ? rootQuestLogProgress.completed : "–"
            color: rootQuestLogProgress.theme.on_surface
            font.pixelSize: rootQuestLogProgress.compact ? 13 : 24
            font.weight: Font.DemiBold
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: rootQuestLogProgress.total > 0
            text: "OF " + rootQuestLogProgress.total
            color: rootQuestLogProgress.theme.secondary
            font.pixelSize: rootQuestLogProgress.compact ? 8 : 10
        }
    }
}
