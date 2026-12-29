import QtQuick

// What makes a pane of glass: a sheen from the top left, and an edge that is bright where
// the light comes in and where it leaves.
Canvas {
    id: rootCityGlass

    property real round: 0
    property color edge
    property color farEdge
    readonly property string paints: [edge, farEdge, round, width, height, visible].join()

    onPaintsChanged: requestPaint()
    onPaint: {
        const ctx = getContext("2d");
        const across = stops => {
            const light = ctx.createLinearGradient(0, 0, width, height);

            stops.forEach(stop => light.addColorStop(stop[0], String(Qt.alpha(stop[1], stop[2]))));
            return light;
        };

        ctx.reset();
        ctx.beginPath();
        ctx.roundedRect(0, 0, width, height, round, round);
        ctx.fillStyle = across([[0, edge, 0.15], [0.32, edge, 0.045], [0.33, edge, 0.02], [0.75, edge, 0.01], [1, farEdge, 0.1]]);
        ctx.fill();

        ctx.beginPath();
        ctx.roundedRect(0.75, 0.75, width - 1.5, height - 1.5, round - 0.75, round - 0.75);
        ctx.lineWidth = 1.5;
        ctx.strokeStyle = across([[0, edge, 0.7], [0.3, edge, 0.16], [0.7, edge, 0.1], [1, farEdge, 0.65]]);
        ctx.stroke();
    }
}
