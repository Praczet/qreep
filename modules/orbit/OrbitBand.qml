import QtQuick

// The string the planets hang on: one soft closed curve through the centres of the
// planets on the ring, in ring order, redrawn every frame while they move. When they
// float, spiral out of the sun or slide aside for the selected one, it goes with them.
// A faint wide stroke under a thin one, so it reads as a band with a thread in it.
Canvas {
    id: rootOrbitBand

    required property QtObject ot
    // The planets on the ring, in ring order. Items with x, y, width, height.
    property var planets: []
    // Where the middle of the screen is, in the planets' parent's coordinates.
    required property real originX
    required property real originY
    property real reach: 0
    property bool running: false

    width: reach * 2
    height: width
    x: originX - width / 2
    y: originY - height / 2

    // Planets never stop floating, so neither does the string; only while Orbit is open.
    FrameAnimation {
        running: rootOrbitBand.running && rootOrbitBand.visible
        onTriggered: rootOrbitBand.requestPaint()
    }

    onPaint: {
        const ctx = getContext("2d");
        const list = planets;
        const points = list.map(item => ({ x: item.x + item.width / 2 - x, y: item.y + item.height / 2 - y }));
        const k = ot.stringTension / 6;

        ctx.reset();
        if (points.length < 3)
            return;

        // A closed Catmull-Rom curve, written as cubic Béziers.
        ctx.beginPath();
        ctx.moveTo(points[0].x, points[0].y);
        for (let i = 0; i < points.length; i++) {
            const p0 = points[(i - 1 + points.length) % points.length];
            const p1 = points[i];
            const p2 = points[(i + 1) % points.length];
            const p3 = points[(i + 2) % points.length];

            ctx.bezierCurveTo(p1.x + (p2.x - p0.x) * k, p1.y + (p2.y - p0.y) * k, p2.x - (p3.x - p1.x) * k, p2.y - (p3.y - p1.y) * k, p2.x, p2.y);
        }
        ctx.closePath();
        ctx.lineJoin = "round";

        ctx.strokeStyle = ot.orbitBandColor;
        ctx.lineWidth = ot.stringBandWidth;
        ctx.stroke();

        ctx.strokeStyle = ot.orbitLineColor;
        ctx.lineWidth = 1.2;
        ctx.stroke();
    }
}
