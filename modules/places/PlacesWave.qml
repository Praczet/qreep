import QtQuick
import QtQuick.Shapes

// Commits per week as one line: every week is one swing, busy weeks swing wider.
Shape {
    id: rootPlacesWave

    required property QtObject numbers
    required property var counts
    // The busiest week the swings are measured against.
    required property int peak
    property real margin: 6
    property real swell: 1
    property real thickness: 2.5
    property color tone: "white"

    preferredRendererType: Shape.CurveRenderer

    function point(at) {
        return numbers.yearPoint(counts, peak, at, width, height, margin, swell);
    }

    ShapePath {
        strokeColor: rootPlacesWave.tone
        strokeWidth: rootPlacesWave.thickness
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin

        PathPolyline {
            path: Array.from({ length: (rootPlacesWave.counts.length - 1) * 10 + 1 }, (_, index) => {
                const point = rootPlacesWave.point(index / 10);
                return Qt.point(point.x, point.y);
            })
        }
    }
}
