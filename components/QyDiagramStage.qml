import QtQuick

// A diagram and the eye that looks at it: walk, drag, wheel, and the whole of it again. The page
// around it gives the room, the title and the keyboard: hand the keys to press().
//
// No Quickshell in here. `st` is what QyDiagram needs, and `glideDuration`.
Item {
    id: rootQyDiagramStage

    required property QtObject st
    required property var diagram
    // Where to begin: the key of an element, or "" for a diagram that draws itself.
    property string startKey: ""
    // Off when it comes from somewhere it was drawn already.
    property bool unrolls: true
    // Something lies over it.
    property bool covered: false
    // Kept free, above for a title, and round it.
    property real headRoom: 96
    property real margin: 90
    // How near the eye comes to read one element, at least.
    property real reading: 1
    // While its page arrives.
    property real presence: 1

    property int current: -1
    property bool lively: false
    property bool gliding: true
    // Where the eye is: a point of the diagram, and how near.
    property real eyeX: 0
    property real eyeY: 0
    property real zoom: 1
    readonly property real middleX: width / 2
    readonly property real middleY: headRoom + (height - headRoom - margin * 0.7) / 2

    // You are somewhere else: the key of the element, or "" for the whole of it.
    signal went(string key)
    // A click beside everything, while you already see the whole.
    signal dismissed

    Behavior on eyeX {
        enabled: rootQyDiagramStage.gliding && rootQyDiagramStage.lively
        NumberAnimation { duration: rootQyDiagramStage.st.glideDuration; easing.type: Easing.InOutCubic }
    }
    Behavior on eyeY {
        enabled: rootQyDiagramStage.gliding && rootQyDiagramStage.lively
        NumberAnimation { duration: rootQyDiagramStage.st.glideDuration; easing.type: Easing.InOutCubic }
    }
    Behavior on zoom {
        enabled: rootQyDiagramStage.gliding && rootQyDiagramStage.lively
        NumberAnimation { duration: rootQyDiagramStage.st.glideDuration; easing.type: Easing.InOutCubic }
    }

    // A diagram draws itself once, in the order you read it.
    NumberAnimation {
        id: unroll

        target: picture
        property: "unrolled"
        from: 0
        to: 1
        duration: Math.min(3200, 700 + picture.columns * 230)
    }

    onDiagramChanged: begin()
    onWidthChanged: Qt.callLater(look, true)
    onHeightChanged: Qt.callLater(look, true)
    Component.onCompleted: begin()

    Timer {
        id: settle

        interval: 60
        onTriggered: rootQyDiagramStage.lively = true
    }

    DragHandler {
        property point from

        target: null
        enabled: !rootQyDiagramStage.covered
        onActiveChanged: {
            rootQyDiagramStage.gliding = false;
            from = Qt.point(rootQyDiagramStage.eyeX, rootQyDiagramStage.eyeY);
        }
        onTranslationChanged: {
            if (!active)
                return;
            rootQyDiagramStage.eyeX = from.x - translation.x / rootQyDiagramStage.zoom;
            rootQyDiagramStage.eyeY = from.y - translation.y / rootQyDiagramStage.zoom;
        }
    }

    WheelHandler {
        enabled: !rootQyDiagramStage.covered
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const stage = rootQyDiagramStage;

            stage.gliding = false;
            if (event.pixelDelta.y !== 0 && !(event.modifiers & Qt.ControlModifier) || event.pixelDelta.x !== 0) {
                stage.eyeX -= event.pixelDelta.x / stage.zoom;
                stage.eyeY -= event.pixelDelta.y / stage.zoom;
                return;
            }
            // What is under the pointer stays there.
            const nearer = Math.max(0.15, Math.min(2.5, stage.zoom * Math.pow(1.0015, event.angleDelta.y)));
            const shift = 1 / stage.zoom - 1 / nearer;
            stage.eyeX += (event.x - stage.middleX) * shift;
            stage.eyeY += (event.y - stage.middleY) * shift;
            stage.zoom = nearer;
        }
    }

    // On an element: you are there. Beside everything: the whole picture again. One handler for
    // both, because two would both answer.
    TapHandler {
        enabled: !rootQyDiagramStage.covered
        onTapped: point => {
            const at = rootQyDiagramStage.mapToItem(picture, point.position.x, point.position.y);
            const id = picture.hit(at.x, at.y);

            if (id < 0 && rootQyDiagramStage.current < 0)
                rootQyDiagramStage.dismissed();
            else
                rootQyDiagramStage.go(id);
        }
    }

    QyDiagram {
        id: picture

        x: rootQyDiagramStage.middleX - rootQyDiagramStage.eyeX * scale
        y: rootQyDiagramStage.middleY - rootQyDiagramStage.eyeY * scale
        scale: rootQyDiagramStage.zoom
        transformOrigin: Item.TopLeft
        opacity: rootQyDiagramStage.presence
        st: rootQyDiagramStage.st
        diagram: rootQyDiagramStage.diagram
        current: rootQyDiagramStage.current

        onArranged: rootQyDiagramStage.look(true)
    }

    // True when the key was one of its own: arrows, h j k l, f.
    function press(event) {
        const way = {
            [Qt.Key_Left]: [-1, 0], [Qt.Key_H]: [-1, 0], [Qt.Key_Right]: [1, 0], [Qt.Key_L]: [1, 0],
            [Qt.Key_Up]: [0, -1], [Qt.Key_K]: [0, -1], [Qt.Key_Down]: [0, 1], [Qt.Key_J]: [0, 1]
        }[event.key];

        if (event.key === Qt.Key_F)
            go(-1);
        else if (way && diagram.nodes.length > 0)
            // The first step goes to where the diagram begins.
            go(current < 0 ? beginning() : picture.neighbour(current, ...way));
        else
            return false;
        return true;
    }

    // Where the middle of the diagram is now, on the stage.
    readonly property point pictureMiddle: Qt.point(picture.x + picture.width * zoom / 2, picture.y + picture.height * zoom / 2)
    // How near the eye is when it sees all of it.
    readonly property real wholeZoom: picture.width > 0 ? Math.min(1.35, (width - margin * 1.4) / picture.width, (height - headRoom - margin * 1.2) / picture.height) : 1

    // The middle of an element, on the stage.
    function place(id) {
        const box = picture.plan.boxes[id];

        return picture.mapToItem(rootQyDiagramStage, box.x + box.width / 2, box.y + box.height / 2);
    }

    function beginning() {
        return diagram.nodes.reduce((best, node, id) => node.col < diagram.nodes[best].col || node.col === diagram.nodes[best].col && node.row < diagram.nodes[best].row ? id : best, 0);
    }

    // A diagram arrives: as you left it, or drawing itself.
    function begin() {
        lively = false;
        settle.stop();
        current = diagram.nodes.findIndex(node => node.key === startKey);
        if (current < 0)
            went("");
        if (current < 0 && unrolls) {
            unroll.restart();
        } else {
            unroll.stop();
            picture.unrolled = 1;
        }
        settle.start();
    }

    function go(id) {
        current = id;
        went(id < 0 ? "" : diagram.nodes[id].key);
        gliding = true;
        look(id < 0);
    }

    // The whole picture, or near enough to read where you are. Moves only when it must.
    function look(always) {
        const plan = picture.plan;

        if (plan.boxes.length !== diagram.nodes.length || plan.boxes.length === 0 || width <= 0 || height <= 0)
            return;
        const roomX = width - margin * 1.4;
        const roomY = height - headRoom - margin * 1.2;
        const all = wholeZoom;

        // What you can read anyway stays in sight as a whole.
        if (current < 0 || all >= 0.75) {
            if (always || current < 0 || Math.abs(zoom - all) > 0.01 && zoom < 0.75) {
                zoom = all;
                eyeX = plan.width / 2;
                eyeY = plan.height / 2;
            }
            if (always || current < 0)
                return;
        }
        const box = plan.boxes[current];
        const goal = Math.max(zoom, Math.min(reading, roomX / (box.width + 200)), 0.75);
        const inside = Math.abs(goal - zoom) < 0.01 && Math.abs(box.x + box.width / 2 - eyeX) + box.width / 2 < roomX / 2 / goal - 60 && Math.abs(box.y + box.height / 2 - eyeY) + box.height / 2 < roomY / 2 / goal - 20;

        if (inside && !always)
            return;
        zoom = goal;
        eyeX = box.x + box.width / 2;
        eyeY = plan.height * goal < roomY ? plan.height / 2 : box.y + box.height / 2;
    }
}
