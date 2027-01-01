import QtQuick
import "../../components"

// `t`: the diagrams of a file as a diagram of its own. Every box holds the real one in small, in the
// order of the file, and the one you choose comes nearer until it is the page.
//
// No Quickshell in here. It holds the keyboard while it is open, and gives it back.
Item {
    id: rootByMySoulAtlas

    required property QtObject st
    property var diagrams: []
    // The one on the page, and where its middle is there and how big it stands: {x, y, zoom}.
    property int at: 0
    property var landing: ({ x: width / 2, y: height / 2, zoom: 1 })

    property bool opened: false
    property real presence: opened ? 1 : 0
    readonly property bool showing: presence > 0
    property Item before: null
    property int chosen: 0
    property int columns: 1
    property var boxes: []
    // For the title, and a little air.
    readonly property int head: st.headRoom + 26

    signal picked(int at)

    visible: opened || showing
    enabled: opened

    Behavior on presence {
        NumberAnimation { duration: rootByMySoulAtlas.st.glideDuration; easing.type: Easing.InOutCubic }
    }

    onWidthChanged: arrange()
    onHeightChanged: arrange()
    onDiagramsChanged: {
        close();
        arrange();
    }

    function open() {
        if (opened || diagrams.length === 0)
            return;
        before = Window.activeFocusItem;
        chosen = at;
        opened = true;
        forceActiveFocus();
    }

    function close() {
        if (!opened)
            return;
        opened = false;
        focus = false;
        if (before)
            before.forceActiveFocus();
        before = null;
    }

    // Back to where you were, whatever you looked at here.
    function turnBack() {
        chosen = at;
        close();
    }

    function go(id) {
        chosen = id;
        picked(id);
        close();
    }

    // As many in a row as gives the biggest boxes.
    function arrange() {
        const count = diagrams.length;
        const roomX = width - st.margin * 2;
        const roomY = height - head - st.margin;
        let best = 0;

        if (count === 0 || roomX <= 0 || roomY <= 0) {
            boxes = [];
            return;
        }
        for (let wide = 1; wide <= count; wide++) {
            const size = Math.min((roomX + st.atlasGap) / wide - st.atlasGap, ((roomY + st.atlasGap) / Math.ceil(count / wide) - st.atlasGap) * 1.55, 620);

            if (size > best + 1) {
                best = size;
                columns = wide;
            }
        }
        const tall = best / 1.55;
        const rows = Math.ceil(count / columns);
        const left = (width - columns * best - (columns - 1) * st.atlasGap) / 2;
        const top = head + (roomY - rows * tall - (rows - 1) * st.atlasGap) / 2;
        boxes = diagrams.map((_, id) => Qt.rect(left + (id % columns) * (best + st.atlasGap), top + Math.floor(id / columns) * (tall + st.atlasGap), best, tall));
    }

    // From one box to the next; at the end of a row it swings back through the gap below.
    function way(id) {
        const a = boxes[id], b = boxes[id + 1];
        const x1 = a.right + 3, y1 = a.y + a.height / 2, x2 = b.x - 5, y2 = b.y + b.height / 2;
        const points = [Qt.point(x1, y1)];

        if (b.y === a.y) {
            points.push(Qt.point((x1 + x2) / 2, y1), Qt.point((x1 + x2) / 2, y2), Qt.point(x2, y2));
        } else {
            const middle = (a.bottom + b.y) / 2;
            const r = st.atlasGap * 0.4;
            const to = (x, y) => {
                const from = points[points.length - 1], there = Qt.point(x, y);
                points.push(from, there, there);
            };
            // A quarter of a circle: `flat` when it leaves sideways.
            const turn = (x, y, flat) => {
                const from = points[points.length - 1], k = 0.55;
                points.push(flat ? Qt.point(from.x + (x - from.x) * k, from.y) : Qt.point(from.x, from.y + (y - from.y) * k), flat ? Qt.point(x, y - (y - from.y) * k) : Qt.point(x - (x - from.x) * k, y), Qt.point(x, y));
            };

            turn(x1 + r, y1 + r, true);
            to(x1 + r, middle - r);
            turn(x1, middle, false);
            to(x2, middle);
            turn(x2 - r, middle + r, true);
            to(x2 - r, y2 - r);
            turn(x2, y2, false);
        }
        return { points: points, tip: Qt.point(x2, y2), angle: 0, say: Qt.point(0, 0), dots: false };
    }

    function hueOf(id) {
        return st.hues.along(diagrams.length > 1 ? id / (diagrams.length - 1) : 0, 0.5);
    }

    Keys.onPressed: event => {
        const step = { [Qt.Key_Left]: -1, [Qt.Key_H]: -1, [Qt.Key_Backtab]: -1, [Qt.Key_Right]: 1, [Qt.Key_L]: 1, [Qt.Key_Tab]: 1, [Qt.Key_Up]: -columns, [Qt.Key_K]: -columns, [Qt.Key_Down]: columns, [Qt.Key_J]: columns }[event.key];

        event.accepted = true;
        if (event.key === Qt.Key_Escape || event.key === Qt.Key_T)
            turnBack();
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)
            go(chosen);
        else if (step !== undefined && chosen + step >= 0 && chosen + step < diagrams.length)
            chosen += step;
        // Down into a short last row.
        else if (step === columns && Math.floor(chosen / columns) < Math.floor((diagrams.length - 1) / columns))
            chosen = diagrams.length - 1;
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        onClicked: rootByMySoulAtlas.turnBack()
        onWheel: wheel => wheel.accepted = true
    }

    QyDiagramLayout {
        id: layout
    }

    Item {
        id: world

        // Asks again when the boxes are made.
        property int made: 0
        readonly property var box: made >= 0 ? cards.itemAt(rootByMySoulAtlas.chosen) : null
        readonly property real far: 1 - rootByMySoulAtlas.presence
        // Closed, the small one lies exactly on the big one, so they can change places.
        readonly property real nearest: box && box.small > 0 ? rootByMySoulAtlas.landing.zoom / box.small : 1
        readonly property real middleX: box ? box.x + box.width / 2 : 0
        readonly property real middleY: box ? box.y + box.pictureY : 0

        transformOrigin: Item.TopLeft
        scale: Math.pow(nearest, far)
        x: middleX + (rootByMySoulAtlas.landing.x - middleX) * far - middleX * scale
        y: middleY + (rootByMySoulAtlas.landing.y - middleY) * far - middleY * scale
        Repeater {
            model: Math.max(0, rootByMySoulAtlas.boxes.length - 1)

            QyDiagramArrow {
                required property int index

                st: rootByMySoulAtlas.st
                geometry: layout
                way: rootByMySoulAtlas.way(index)
                first: rootByMySoulAtlas.hueOf(index)
                last: rootByMySoulAtlas.hueOf(index + 1)
                opacity: 0.7 * Math.max(0, rootByMySoulAtlas.presence * 3 - 2)
            }
        }

        Repeater {
            id: cards

            model: rootByMySoulAtlas.boxes
            onItemAdded: world.made += 1

            Item {
                id: card

                required property var modelData
                required property int index
                readonly property var diagram: rootByMySoulAtlas.diagrams[index] || ({ title: "", nodes: [], edges: [], lanes: [] })
                readonly property color hue: rootByMySoulAtlas.hueOf(index)
                readonly property bool chosen: rootByMySoulAtlas.chosen === index
                readonly property real small: picture.width > 0 ? Math.min((width - 44) / picture.width, (height - 76) / picture.height, 0.8) : 0
                readonly property real pictureY: 46 + (height - 46 - 20) / 2

                x: modelData.x
                y: modelData.y
                width: modelData.width
                height: modelData.height

                Rectangle {
                    anchors.fill: parent
                    radius: 22
                    color: Qt.tint(rootByMySoulAtlas.st.boxColor, Qt.alpha(card.hue, card.chosen ? 0.12 : mouse.containsMouse ? 0.08 : 0.03))
                    border.width: card.chosen ? 2.5 : 1.5
                    border.color: Qt.alpha(card.hue, card.chosen ? 1 : 0.45)
                    // On its way to the page the box goes first.
                    opacity: Math.max(0, rootByMySoulAtlas.presence * 2 - 1)

                    Text {
                        x: 22
                        y: 14
                        width: parent.width - 44
                        text: card.diagram.title
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignHCenter
                        color: card.chosen ? Qt.lighter(card.hue, 1.12) : rootByMySoulAtlas.st.textColor
                        font.pixelSize: 19
                        font.weight: Font.Light
                    }
                }

                QyDiagram {
                    id: picture

                    x: card.width / 2 - width * scale / 2
                    y: card.pictureY - height * scale / 2
                    scale: card.small
                    transformOrigin: Item.TopLeft
                    st: rootByMySoulAtlas.st
                    diagram: card.diagram
                    opacity: card.chosen ? 1 : Math.max(0, rootByMySoulAtlas.presence * 2 - 1) * 0.8
                }

                Text {
                    anchors.centerIn: parent
                    visible: card.diagram.nodes.length === 0
                    text: "nothing in it yet"
                    color: rootByMySoulAtlas.st.faintColor
                    font.pixelSize: 14
                }

                MouseArea {
                    id: mouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: rootByMySoulAtlas.go(card.index)
                }
            }
        }
    }
}
