import QtQuick
import QtQuick.Shapes

// One element of a diagram: a step, an end, a question, data or a file; or only its words.
Item {
    id: rootQyDiagramBox

    required property QtObject st
    required property var node
    property color hue: st.accentColor
    property bool current: false
    // 1 where you look, less beside it.
    property real nearness: 1
    // 0 to 1 while the diagram draws itself.
    property real arrived: 1

    readonly property bool bare: node.bare
    readonly property bool question: node.shape === "question"
    readonly property bool end: node.shape === "end" && !bare
    readonly property real rim: (node.strong ? 3 : 1.6) + (current ? 0.8 : 0)
    readonly property color rimColor: Qt.alpha(hue, current ? 1 : 0.75)

    // As big as its words ask for; the page may make it longer.
    readonly property real naturalWidth: bare ? label.contentWidth + 18 : question ? label.contentWidth / (1 - label.contentHeight / naturalHeight) + 12 : Math.max(node.shape === "step" ? 96 : 74, label.contentWidth + (end ? 44 : 36))
    readonly property real naturalHeight: bare ? label.contentHeight + 14 : question ? label.contentHeight * 2 + 26 : label.contentHeight + 26 + (node.shape === "data" ? 10 : 0)

    signal picked

    opacity: (0.3 + 0.7 * nearness) * Math.min(1, arrived * 1.6)
    // Set down, with a little bounce.
    scale: 0.86 + 0.14 * (1 + 2.4 * Math.pow(arrived - 1, 3) + 1.4 * Math.pow(arrived - 1, 2))

    Behavior on opacity {
        enabled: rootQyDiagramBox.arrived === 1
        NumberAnimation { duration: 260 }
    }

    // Curves, not a Rectangle: that one frays and shows a seam when the page is zoomed.
    Loader {
        active: !rootQyDiagramBox.bare && (rootQyDiagramBox.node.shape === "step" || rootQyDiagramBox.end)
        anchors.fill: parent

        sourceComponent: Shape {
            id: slab

            readonly property real rim: rootQyDiagramBox.end ? (rootQyDiagramBox.current ? 2.5 : 0) : rootQyDiagramBox.rim

            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: rootQyDiagramBox.end ? rootQyDiagramBox.hue : rootQyDiagramBox.st.boxColor
                strokeColor: rootQyDiagramBox.end ? Qt.lighter(rootQyDiagramBox.hue, 1.25) : rootQyDiagramBox.rimColor
                strokeWidth: slab.rim > 0 ? slab.rim : -1

                PathRectangle {
                    x: slab.rim / 2
                    y: slab.rim / 2
                    width: slab.width - slab.rim
                    height: slab.height - slab.rim
                    radius: rootQyDiagramBox.end ? height / 2 : 15
                }
            }
        }
    }

    Loader {
        active: rootQyDiagramBox.question && !rootQyDiagramBox.bare
        anchors.fill: parent

        sourceComponent: Shape {
            id: diamond

            // The corners are a little round: `a` along the side, `b` down it.
            readonly property real a: 9
            readonly property real b: a * height / width

            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: rootQyDiagramBox.st.boxColor
                strokeColor: rootQyDiagramBox.rimColor
                strokeWidth: rootQyDiagramBox.rim
                startX: diamond.a
                startY: diamond.height / 2 - diamond.b

                PathLine { x: diamond.width / 2 - diamond.a; y: diamond.b }
                PathQuad { x: diamond.width / 2 + diamond.a; y: diamond.b; controlX: diamond.width / 2; controlY: 0 }
                PathLine { x: diamond.width - diamond.a; y: diamond.height / 2 - diamond.b }
                PathQuad { x: diamond.width - diamond.a; y: diamond.height / 2 + diamond.b; controlX: diamond.width; controlY: diamond.height / 2 }
                PathLine { x: diamond.width / 2 + diamond.a; y: diamond.height - diamond.b }
                PathQuad { x: diamond.width / 2 - diamond.a; y: diamond.height - diamond.b; controlX: diamond.width / 2; controlY: diamond.height }
                PathLine { x: diamond.a; y: diamond.height / 2 + diamond.b }
                PathQuad { x: diamond.a; y: diamond.height / 2 - diamond.b; controlX: 0; controlY: diamond.height / 2 }
            }
        }
    }

    Loader {
        active: rootQyDiagramBox.node.shape === "data" && !rootQyDiagramBox.bare
        anchors.fill: parent

        sourceComponent: Shape {
            id: drum

            readonly property real lid: 9

            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: rootQyDiagramBox.st.boxColor
                strokeColor: rootQyDiagramBox.rimColor
                strokeWidth: rootQyDiagramBox.rim
                startX: 0
                startY: drum.lid

                PathArc { x: drum.width; y: drum.lid; radiusX: drum.width / 2; radiusY: drum.lid }
                PathLine { x: drum.width; y: drum.height - drum.lid }
                PathArc { x: 0; y: drum.height - drum.lid; radiusX: drum.width / 2; radiusY: drum.lid }
                PathLine { x: 0; y: drum.lid }
                PathArc { x: drum.width; y: drum.lid; radiusX: drum.width / 2; radiusY: drum.lid; direction: PathArc.Counterclockwise }
            }
        }
    }

    Loader {
        active: rootQyDiagramBox.node.shape === "file" && !rootQyDiagramBox.bare
        anchors.fill: parent

        sourceComponent: Shape {
            id: sheet

            readonly property real fold: 17

            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: rootQyDiagramBox.st.boxColor
                strokeColor: rootQyDiagramBox.rimColor
                strokeWidth: rootQyDiagramBox.rim
                joinStyle: ShapePath.RoundJoin
                startX: 0
                startY: 0

                PathLine { x: sheet.width - sheet.fold; y: 0 }
                PathLine { x: sheet.width; y: sheet.fold }
                PathLine { x: sheet.width; y: sheet.height }
                PathLine { x: 0; y: sheet.height }
                PathLine { x: 0; y: 0 }
            }
            ShapePath {
                fillColor: Qt.alpha(rootQyDiagramBox.hue, 0.5)
                strokeWidth: -1
                startX: sheet.width - sheet.fold
                startY: 0

                PathLine { x: sheet.width - sheet.fold; y: sheet.fold }
                PathLine { x: sheet.width; y: sheet.fold }
            }
        }
    }

    Text {
        id: label

        readonly property real most: rootQyDiagramBox.question ? 130 : 190 * rootQyDiagramBox.node.span

        anchors.centerIn: parent
        anchors.verticalCenterOffset: rootQyDiagramBox.node.shape === "data" && !rootQyDiagramBox.bare ? 5 : 0
        width: Math.min(measure.implicitWidth, most)
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
        text: rootQyDiagramBox.node.text
        color: rootQyDiagramBox.end ? rootQyDiagramBox.st.markTextColor : rootQyDiagramBox.bare ? Qt.lighter(rootQyDiagramBox.hue, 1.08) : rootQyDiagramBox.st.textColor
        font.pixelSize: (rootQyDiagramBox.bare ? 19 : rootQyDiagramBox.question ? 15 : 16) + (rootQyDiagramBox.node.strong ? rootQyDiagramBox.bare ? 6 : 2 : 0)
        font.weight: rootQyDiagramBox.node.strong ? Font.DemiBold : Font.Normal
        font.italic: rootQyDiagramBox.bare && rootQyDiagramBox.question

        // How long the words are in one line. Asking the label itself would go round in a circle.
        Text {
            id: measure

            visible: false
            textFormat: Text.PlainText
            text: label.text
            font: label.font
        }
    }

    // How long it takes, on the corner, out of the way of the arrows.
    Shape {
        id: bead

        visible: rootQyDiagramBox.node.time.length > 0
        x: parent.width - width / 2 - 8
        y: -height / 2
        width: clock.implicitWidth + 17
        height: 23
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: rootQyDiagramBox.hue
            strokeWidth: -1

            PathRectangle {
                width: bead.width
                height: bead.height
                radius: bead.height / 2
            }
        }

        Text {
            id: clock

            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: rootQyDiagramBox.node.time
            color: rootQyDiagramBox.st.markTextColor
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
    }

    TapHandler {
        onTapped: rootQyDiagramBox.picked()
    }
}
