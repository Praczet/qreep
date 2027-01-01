import QtQuick
import QtQuick.Shapes

// One arrow of a diagram: a band, thick where it leaves and thin where it arrives, or a row of
// dots for what is added while something runs. Its colour goes from the one box to the other.
Item {
    id: rootQyDiagramArrow

    required property QtObject st
    required property QtObject geometry
    // {points, tip, angle, say, dots} from QyDiagramLayout.
    required property var way
    property color first: st.accentColor
    property color last: first
    property string words: ""
    property real nearness: 1
    // 0 to 1 while it draws itself.
    property real grown: 1

    readonly property var line: geometry.along(way.points)
    readonly property int reach: Math.ceil((line.length - 1) * grown)
    readonly property real thick: 7.5
    readonly property real thin: 2.6

    visible: grown > 0
    opacity: 0.2 + 0.8 * nearness

    Behavior on opacity {
        enabled: rootQyDiagramArrow.grown === 1
        NumberAnimation { duration: 260 }
    }

    Loader {
        active: !rootQyDiagramArrow.way.dots && rootQyDiagramArrow.reach > 0
        opacity: 0.75

        sourceComponent: Shape {
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: -1
                fillGradient: LinearGradient {
                    x1: rootQyDiagramArrow.line[0].x
                    y1: rootQyDiagramArrow.line[0].y
                    x2: rootQyDiagramArrow.way.tip.x
                    y2: rootQyDiagramArrow.way.tip.y

                    GradientStop { position: 0; color: rootQyDiagramArrow.first }
                    GradientStop { position: 1; color: rootQyDiagramArrow.last }
                }

                PathPolyline {
                    path: rootQyDiagramArrow.band()
                }
            }
        }
    }

    Repeater {
        model: rootQyDiagramArrow.way.dots ? rootQyDiagramArrow.beads() : []

        Rectangle {
            required property var modelData

            x: modelData.x - 1.8
            y: modelData.y - 1.8
            width: 3.6
            height: 3.6
            radius: 1.8
            color: Qt.tint(rootQyDiagramArrow.first, Qt.alpha(rootQyDiagramArrow.last, modelData.along))
            visible: modelData.along <= rootQyDiagramArrow.grown
        }
    }

    Shape {
        x: rootQyDiagramArrow.way.tip.x
        y: rootQyDiagramArrow.way.tip.y
        rotation: rootQyDiagramArrow.way.angle
        transformOrigin: Item.TopLeft
        opacity: Math.max(0, rootQyDiagramArrow.grown * 5 - 4)
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: rootQyDiagramArrow.last
            strokeWidth: -1
            startX: 1
            startY: 0

            PathLine { x: -11; y: -5.5 }
            PathQuad { x: -11; y: 5.5; controlX: -7; controlY: 0 }
            PathLine { x: 1; y: 0 }
        }
    }

    Text {
        // 0 begins at the spot, 1 ends there, 2 is around it.
        readonly property var spot: rootQyDiagramArrow.way.say

        x: spot.x - (spot.align === 1 ? width : spot.align === 2 ? width / 2 : 0)
        y: spot.y - height / 2
        opacity: Math.max(0, rootQyDiagramArrow.grown * 3 - 2)
        textFormat: Text.PlainText
        text: rootQyDiagramArrow.words
        color: rootQyDiagramArrow.st.dimColor
        font.pixelSize: 14
        font.italic: true
    }

    // The outline of the band, as far as it has come: there on one side, and back on the other.
    function band() {
        const one = [], other = [];
        const count = line.length - 1;

        for (let at = 0; at <= reach; at++) {
            const p = line[Math.max(0, at - 1)], q = line[Math.min(count, at + 1)];
            const x = q.x - p.x, y = q.y - p.y;
            const long = Math.hypot(x, y) || 1;
            const half = (thick + (thin - thick) * Math.min(1, 1.5 * at / count)) / 2;
            one.push(Qt.point(line[at].x - y / long * half, line[at].y + x / long * half));
            other.push(Qt.point(line[at].x + y / long * half, line[at].y - x / long * half));
        }
        return one.concat(other.reverse(), [one[0]]);
    }

    function beads() {
        const found = [];
        const far = [0];

        for (let at = 1; at < line.length; at++)
            far.push(far[at - 1] + Math.hypot(line[at].x - line[at - 1].x, line[at].y - line[at - 1].y));
        const all = far[far.length - 1];
        for (let at = 1, run = 4; run < all; run += 8.5) {
            while (far[at] < run)
                at++;
            const t = (run - far[at - 1]) / (far[at] - far[at - 1]);
            found.push({ x: line[at - 1].x + (line[at].x - line[at - 1].x) * t, y: line[at - 1].y + (line[at].y - line[at - 1].y) * t, along: run / all });
        }
        return found;
    }
}
