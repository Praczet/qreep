import QtQuick
import "../../components"

// The page: one diagram of the file, where you are in it, and the eye that follows you.
//
// No Quickshell in here, so it can be drawn without the shell. `service` remembers
// {file, at, currentKey, error}, so a diagram you left comes back as it was.
Item {
    id: rootByMySoulBody

    required property QtObject st
    required property QtObject service
    required property QreepEntrance entrance
    // The code beside the diagram. It is remembered.
    property bool coded: false

    readonly property var diagrams: service.file ? service.file.diagrams : []
    readonly property var diagram: diagrams[service.at] || ({ title: service.file ? service.file.title : "", code: "", nodes: [], edges: [], lanes: [], problems: [] })
    property int current: -1
    property bool lively: false
    property bool gliding: true
    // Where the eye is: a point of the diagram, and how near.
    property real eyeX: 0
    property real eyeY: 0
    property real zoom: 1
    // What the code leaves free.
    readonly property real paneRoom: coded && diagram.nodes.length > 0 ? code.width + 60 : 0
    readonly property real middleX: paneRoom + (width - paneRoom) / 2
    readonly property real middleY: st.headRoom + (height - st.headRoom - st.margin * 0.7) / 2
    readonly property string complaint: service.error || diagram.problems.join("\n")

    signal codedPicked(bool coded)
    signal closeRequested
    signal editRequested
    signal mapRequested

    focus: true
    clip: true

    Behavior on eyeX {
        enabled: rootByMySoulBody.gliding && rootByMySoulBody.lively
        NumberAnimation { duration: rootByMySoulBody.st.glideDuration; easing.type: Easing.InOutCubic }
    }
    Behavior on eyeY {
        enabled: rootByMySoulBody.gliding && rootByMySoulBody.lively
        NumberAnimation { duration: rootByMySoulBody.st.glideDuration; easing.type: Easing.InOutCubic }
    }
    Behavior on zoom {
        enabled: rootByMySoulBody.gliding && rootByMySoulBody.lively
        NumberAnimation { duration: rootByMySoulBody.st.glideDuration; easing.type: Easing.InOutCubic }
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
    onPaneRoomChanged: Qt.callLater(look, true)
    Component.onCompleted: begin()

    Timer {
        id: settle

        interval: 60
        onTriggered: rootByMySoulBody.lively = true
    }

    DragHandler {
        property point from

        target: null
        enabled: help.presence === 0
        onActiveChanged: {
            rootByMySoulBody.gliding = false;
            from = Qt.point(rootByMySoulBody.eyeX, rootByMySoulBody.eyeY);
        }
        onTranslationChanged: {
            if (!active)
                return;
            rootByMySoulBody.eyeX = from.x - translation.x / rootByMySoulBody.zoom;
            rootByMySoulBody.eyeY = from.y - translation.y / rootByMySoulBody.zoom;
        }
    }

    WheelHandler {
        enabled: help.presence === 0
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const body = rootByMySoulBody;

            body.gliding = false;
            if (event.pixelDelta.y !== 0 && !(event.modifiers & Qt.ControlModifier) || event.pixelDelta.x !== 0) {
                body.eyeX -= event.pixelDelta.x / body.zoom;
                body.eyeY -= event.pixelDelta.y / body.zoom;
                return;
            }
            // What is under the pointer stays there.
            const nearer = Math.max(0.15, Math.min(2.5, body.zoom * Math.pow(1.0015, event.angleDelta.y)));
            const shift = 1 / body.zoom - 1 / nearer;
            body.eyeX += (event.x - body.middleX) * shift;
            body.eyeY += (event.y - body.middleY) * shift;
            body.zoom = nearer;
        }
    }

    // A tap beside everything: the whole picture again.
    TapHandler {
        enabled: help.presence === 0
        onTapped: rootByMySoulBody.go(-1)
    }

    Item {
        id: page

        anchors.fill: parent
        layer.enabled: help.presence > 0
        layer.effect: QySoften {
            amount: help.presence
        }

        // Beside the code, never under it. A layer, because the curves of a Shape ignore `clip`.
        Item {
            id: stage

            x: rootByMySoulBody.paneRoom
            width: parent.width - x
            height: parent.height
            layer.enabled: x > 0

            QyDiagram {
                id: picture

                x: rootByMySoulBody.middleX - stage.x - rootByMySoulBody.eyeX * scale
                y: rootByMySoulBody.middleY - rootByMySoulBody.eyeY * scale
                scale: rootByMySoulBody.zoom
                transformOrigin: Item.TopLeft
                opacity: rootByMySoulBody.entrance.shown(1)
                st: rootByMySoulBody.st
                diagram: rootByMySoulBody.diagram
                current: rootByMySoulBody.current

                onPicked: id => rootByMySoulBody.go(id)
                onArranged: rootByMySoulBody.look(true)
            }
        }

        ByMySoulCode {
            id: code

            x: 40
            anchors.verticalCenter: parent.verticalCenter
            st: rootByMySoulBody.st
            most: rootByMySoulBody.width * 0.38
            code: rootByMySoulBody.diagram.code
            line: rootByMySoulBody.current >= 0 ? rootByMySoulBody.diagram.nodes[rootByMySoulBody.current].line : -1
            shown: rootByMySoulBody.paneRoom > 0 && rootByMySoulBody.entrance.shown(1) > 0.5
        }

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 34
            spacing: 4
            opacity: rootByMySoulBody.entrance.shown(0)

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                textFormat: Text.PlainText
                text: rootByMySoulBody.diagram.title
                color: rootByMySoulBody.st.textColor
                font.pixelSize: rootByMySoulBody.st.titlePixelSize
                font.weight: Font.ExtraLight
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: rootByMySoulBody.diagrams.length > 1
                textFormat: Text.PlainText
                text: rootByMySoulBody.service.at + 1 + " of " + rootByMySoulBody.diagrams.length
                color: rootByMySoulBody.st.faintColor
                font.pixelSize: rootByMySoulBody.st.hintPixelSize
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 26
            width: Math.min(parent.width - 120, 1100)
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
            opacity: rootByMySoulBody.entrance.shown(2) * (rootByMySoulBody.complaint || rootByMySoulBody.current < 0 ? 1 : 0)
            text: rootByMySoulBody.complaint || "arrows walk  ·  c code  ·  e edit" + (rootByMySoulBody.diagrams.length > 1 ? "  ·  tab next diagram" : "") + "  ·  f1 all keys  ·  esc"
            color: rootByMySoulBody.complaint ? rootByMySoulBody.st.errorColor : rootByMySoulBody.st.faintColor
            font.pixelSize: rootByMySoulBody.st.hintPixelSize
        }
    }

    ByMySoulHelp {
        id: help

        anchors.fill: parent
        st: rootByMySoulBody.st
    }

    Keys.onPressed: event => {
        const ways = {
            [Qt.Key_Left]: [-1, 0], [Qt.Key_H]: [-1, 0], [Qt.Key_Right]: [1, 0], [Qt.Key_L]: [1, 0],
            [Qt.Key_Up]: [0, -1], [Qt.Key_K]: [0, -1], [Qt.Key_Down]: [0, 1], [Qt.Key_J]: [0, 1]
        };

        event.accepted = true;
        if (event.key === Qt.Key_F1)
            help.open();
        else if (event.key === Qt.Key_Escape)
            closeRequested();
        else if (event.key === Qt.Key_E)
            editRequested();
        else if (event.key === Qt.Key_M)
            mapRequested();
        else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)
            turn(event.key === Qt.Key_Tab ? 1 : -1);
        else if (event.key === Qt.Key_C)
            codedPicked(!coded);
        else if (event.key === Qt.Key_F)
            go(-1);
        else if (ways[event.key] && diagram.nodes.length > 0)
            // The first step goes to where the diagram begins.
            go(current < 0 ? beginning() : picture.neighbour(current, ...ways[event.key]));
        else
            event.accepted = false;
    }

    function beginning() {
        return diagram.nodes.reduce((best, node, id) => node.col < diagram.nodes[best].col || node.col === diagram.nodes[best].col && node.row < diagram.nodes[best].row ? id : best, 0);
    }

    // A diagram arrives: as you left it, or drawing itself.
    function begin() {
        const before = service.currentKey;

        lively = false;
        settle.stop();
        current = diagram.nodes.findIndex(node => node.key === before);
        if (current < 0) {
            service.currentKey = "";
            unroll.restart();
        } else {
            unroll.stop();
            picture.unrolled = 1;
        }
        settle.start();
    }

    function turn(step) {
        if (diagrams.length < 2)
            return;
        service.currentKey = "";
        service.at = (service.at + step + diagrams.length) % diagrams.length;
    }

    function go(id) {
        current = id;
        service.currentKey = id < 0 ? "" : diagram.nodes[id].key;
        gliding = true;
        look(id < 0);
    }

    // The whole picture, or near enough to read where you are. Moves only when it must.
    function look(always) {
        const plan = picture.plan;

        if (plan.boxes.length !== diagram.nodes.length || plan.boxes.length === 0 || width <= 0 || height <= 0)
            return;
        const roomX = width - paneRoom - st.margin * 1.4;
        const roomY = height - st.headRoom - st.margin * 1.2;
        const all = Math.min(1.35, roomX / plan.width, roomY / plan.height);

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
        const goal = Math.max(zoom, Math.min(1, roomX / (box.width + 200)), 0.75);
        const inside = Math.abs(goal - zoom) < 0.01 && Math.abs(box.x + box.width / 2 - eyeX) + box.width / 2 < roomX / 2 / goal - 60 && Math.abs(box.y + box.height / 2 - eyeY) + box.height / 2 < roomY / 2 / goal - 20;

        if (inside && !always)
            return;
        zoom = goal;
        eyeX = box.x + box.width / 2;
        eyeY = plan.height * goal < roomY ? plan.height / 2 : box.y + box.height / 2;
    }
}
