import QtQuick

// A whole diagram, as big as it needs to be: one entry of `diagrams` from tools/bymysoul.
//
// No Quickshell in here. `st` needs accentColor, textColor, dimColor, boxColor, markTextColor and
// `hues`, a QyHues. The page around it decides how near you are and what is current.
Item {
    id: rootQyDiagram

    required property QtObject st
    required property var diagram
    // The element you are at, or -1 for the whole picture.
    property int current: -1
    // 0 nothing, 1 all of it. It is drawn in the order you read it.
    property real unrolled: 1
    property var plan: ({ boxes: [], lanes: [], arrows: [], width: 0, height: 0 })
    readonly property int columns: diagram.nodes.reduce((most, node) => Math.max(most, node.col + node.span), 0)
    readonly property real clock: unrolled * (columns + 1.6)

    signal arranged

    width: plan.width
    height: plan.height

    QyDiagramLayout {
        id: layout
    }

    TextMetrics {
        id: ruler

        font.pixelSize: 14
        font.italic: true
    }

    Repeater {
        id: shelves

        model: rootQyDiagram.diagram.lanes

        Rectangle {
            id: shelf

            required property var modelData
            required property int index
            readonly property var spot: rootQyDiagram.plan.lanes[index] || ({ x: 0, y: 0, width: 0, height: 0 })
            readonly property real nameWidth: name.implicitWidth

            x: spot.x
            y: spot.y
            width: spot.width
            height: spot.height
            radius: 26
            color: Qt.alpha(rootQyDiagram.laneHue(index), 0.055)
            opacity: Math.min(1, rootQyDiagram.unrolled * 5)

            Text {
                id: name

                x: 26
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: shelf.modelData.name
                color: Qt.lighter(rootQyDiagram.laneHue(shelf.index), 1.1)
                font.pixelSize: 22
                font.weight: Font.Light
            }
        }
    }

    Repeater {
        model: rootQyDiagram.plan.arrows

        QyDiagramArrow {
            required property var modelData
            required property int index
            readonly property var edge: rootQyDiagram.diagram.edges[index] || ({ from: 0, to: 0, say: "" })
            // For a moment the old arrows meet the new diagram.
            readonly property var source: rootQyDiagram.diagram.nodes[edge.from] || ({ col: 0, span: 1 })

            st: rootQyDiagram.st
            geometry: layout
            way: modelData
            first: rootQyDiagram.hueOf(edge.from)
            last: rootQyDiagram.hueOf(edge.to)
            words: edge.say
            nearness: rootQyDiagram.current < 0 || edge.from === rootQyDiagram.current || edge.to === rootQyDiagram.current ? 1 : 0.15
            grown: Math.max(0, Math.min(1, rootQyDiagram.clock - source.col - source.span + 0.4))
        }
    }

    Repeater {
        id: crowd

        model: rootQyDiagram.diagram.nodes

        QyDiagramBox {
            required property var modelData
            required property int index
            readonly property var spot: rootQyDiagram.plan.boxes[index] || ({ x: 0, y: 0, width: naturalWidth, height: naturalHeight })

            st: rootQyDiagram.st
            node: modelData
            hue: rootQyDiagram.hueOf(index)
            current: rootQyDiagram.current === index
            nearness: rootQyDiagram.nearnessOf(index)
            arrived: Math.max(0, Math.min(1, rootQyDiagram.clock - modelData.col))
            x: spot.x
            y: spot.y
            width: spot.width
            height: spot.height

            onNaturalWidthChanged: Qt.callLater(rootQyDiagram.arrange)
            onNaturalHeightChanged: Qt.callLater(rootQyDiagram.arrange)
        }
    }

    onDiagramChanged: Qt.callLater(arrange)
    Component.onCompleted: arrange()

    function arrange() {
        const names = [];

        if (crowd.count !== diagram.nodes.length)
            return;
        for (let at = 0; at < shelves.count; at++)
            names.push(shelves.itemAt(at).nameWidth);
        plan = layout.place(diagram, id => ({ width: crowd.itemAt(id).naturalWidth, height: crowd.itemAt(id).naturalHeight }), edge => {
            ruler.text = edge.say;
            return edge.say ? ruler.advanceWidth : 0;
        }, Math.max(0, ...names));
        arranged();
    }

    // The element at a point, or -1.
    function hit(x, y) {
        return plan.boxes.findIndex(box => x >= box.x && x <= box.x + box.width && y >= box.y && y <= box.y + box.height);
    }

    function neighbour(id, x, y) {
        return layout.neighbour(plan, diagram.edges, id, x, y);
    }

    function laneHue(at) {
        const lane = diagram.lanes[at];

        return lane.colour ? st.hues.byName(lane.colour) : st.hues.along(diagram.lanes.length > 1 ? at / (diagram.lanes.length - 1) : 0, 0.5);
    }

    function hueOf(id) {
        const node = diagram.nodes[id];

        if (!node)
            return st.accentColor;
        return node.colour ? st.hues.byName(node.colour) : node.lane >= 0 ? laneHue(node.lane) : st.hues.along(node.along, 0.42);
    }

    function nearnessOf(id) {
        if (current < 0 || current === id)
            return 1;
        return diagram.edges.some(edge => edge.from === current && edge.to === id || edge.to === current && edge.from === id) ? 0.85 : 0.3;
    }
}
