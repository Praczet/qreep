import QtQuick
import QtQuick.Shapes

// The side of a rounded frame that branches grow from: thick along the side, and thinning
// out to nothing along the top and bottom. Its colour goes from the first branch to the last.
Shape {
    id: rootByMyMindRim

    // 1 is the right side of the node, -1 the left one.
    property int way: 1
    property color first: "white"
    property color last: first
    property real radius: 14
    property real thickness: 4
    // How far the top and bottom reach in before they are gone.
    property real arm: 40
    property bool shown: false
    property real grown: shown ? 1 : 0

    readonly property real corner: Math.min(radius, height / 2)
    readonly property real thick: thickness * grown
    readonly property real reach: corner + arm * grown

    visible: grown > 0.01
    preferredRendererType: Shape.CurveRenderer

    Behavior on grown {
        NumberAnimation { duration: 480; easing.type: Easing.OutCubic }
    }

    // `depth` is counted from the outer edge inwards, on either side.
    function at(depth) {
        return way > 0 ? width - depth : depth;
    }

    ShapePath {
        strokeWidth: -1
        fillGradient: LinearGradient {
            x1: 0
            y1: rootByMyMindRim.corner * 0.5
            x2: 0
            y2: rootByMyMindRim.height - rootByMyMindRim.corner * 0.5

            GradientStop { position: 0; color: rootByMyMindRim.first }
            GradientStop { position: 1; color: rootByMyMindRim.last }
        }
        startX: rootByMyMindRim.at(rootByMyMindRim.reach)
        startY: 0

        // Outside, from the top tip to the bottom one.
        PathLine { x: rootByMyMindRim.at(rootByMyMindRim.corner); y: 0 }
        PathQuad { x: rootByMyMindRim.at(0); y: rootByMyMindRim.corner; controlX: rootByMyMindRim.at(0); controlY: 0 }
        PathLine { x: rootByMyMindRim.at(0); y: rootByMyMindRim.height - rootByMyMindRim.corner }
        PathQuad { x: rootByMyMindRim.at(rootByMyMindRim.corner); y: rootByMyMindRim.height; controlX: rootByMyMindRim.at(0); controlY: rootByMyMindRim.height }
        PathLine { x: rootByMyMindRim.at(rootByMyMindRim.reach); y: rootByMyMindRim.height }

        // And back inside.
        PathLine { x: rootByMyMindRim.at(rootByMyMindRim.corner); y: rootByMyMindRim.height - rootByMyMindRim.thick * 0.4 }
        PathQuad { x: rootByMyMindRim.at(rootByMyMindRim.thick); y: rootByMyMindRim.height - rootByMyMindRim.corner; controlX: rootByMyMindRim.at(rootByMyMindRim.thick); controlY: rootByMyMindRim.height - rootByMyMindRim.thick * 0.5 }
        PathLine { x: rootByMyMindRim.at(rootByMyMindRim.thick); y: rootByMyMindRim.corner }
        PathQuad { x: rootByMyMindRim.at(rootByMyMindRim.corner); y: rootByMyMindRim.thick * 0.4; controlX: rootByMyMindRim.at(rootByMyMindRim.thick); controlY: rootByMyMindRim.thick * 0.5 }
        PathLine { x: rootByMyMindRim.at(rootByMyMindRim.reach); y: 0 }
    }
}
