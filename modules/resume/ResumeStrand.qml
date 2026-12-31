import QtQuick
import QtQuick.Shapes

// The page's thread, small enough for the bar: a bead for each todo whose day is today or
// gone, or one quiet bead for "you are here" when nothing is due. No Quickshell imports.
Item {
    id: rootResumeStrand

    required property QtObject rt
    // What is due, late first: [{ days }].
    property var due: []
    // Moves only while you look at it. The bar is always there, and motion costs power.
    property bool running: false
    property real sway: 0

    readonly property int beads: Math.max(1, Math.min(due.length, 3))

    implicitWidth: rt.strandWidth
    implicitHeight: rt.strandHeight

    NumberAnimation on sway {
        from: 0
        to: 2 * Math.PI
        duration: 2600
        loops: Animation.Infinite
        running: rootResumeStrand.running
    }

    function strandY(x) {
        return height / 2 + (height / 2 - 5) * Math.sin(x / width * 2 * Math.PI + sway);
    }

    function path() {
        const found = [];

        for (let step = 0; step <= 20; step++)
            found.push(Qt.point(width * step / 20, strandY(width * step / 20)));
        return found;
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: rootResumeStrand.rt.threadColor
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathPolyline {
                path: rootResumeStrand.path()
            }
        }
    }

    Repeater {
        model: rootResumeStrand.beads

        Rectangle {
            id: bead

            required property int index

            readonly property var item: rootResumeStrand.due[index] || null
            readonly property real at: rootResumeStrand.width * (index + 1) / (rootResumeStrand.beads + 1)

            x: at - width / 2
            y: rootResumeStrand.strandY(at) - height / 2
            width: 8
            height: 8
            radius: 4
            color: !item ? rootResumeStrand.rt.accentColor : item.days < 0 ? rootResumeStrand.rt.errorColor : rootResumeStrand.rt.waitingColor
        }
    }
}
