import QtQuick
import "../../components"
import "../kip"
import "../../core" as Core

// The map itself: what is open, where you are, and the eye that follows you.
//
// No Quickshell in here, so it can be drawn without the shell. `service` remembers
// {map, opened, currentKey, wide, error, trail}, so a map you left comes back as it was.
Item {
    id: rootByMyMindBody

    required property QtObject st
    required property QtObject service
    required property QreepEntrance entrance

    readonly property var nodes: service.map ? service.map.nodes : []
    // The whole family, and what of it is on the map: all of it, or for `t` only the headings.
    property var family: []
    readonly property var outline: outlined ? layout.outline(nodes, family) : null
    readonly property var kin: outline ? outline.kin : family
    property bool outlined: false
    property var seen: []
    property var spots: []
    property int current: 0
    property bool lively: false
    // Where the eye is: a point on the map, and how near.
    property real eyeX: 0
    property real eyeY: 0
    property real zoom: 1
    property bool gliding: true
    // Only where you are, and what is open below it, as big as the screen allows.
    property bool zen: false
    // Search: the words, what they hit, and the view to go back to when you give up.
    property bool typing: false
    property string query: ""
    property var library: []
    property var found: ({ hits: [], glow: [], below: [] })
    property int hit: 0
    property var before: null
    // Something lies over the page.
    readonly property real softness: Math.max(help.presence, openWith.presence, view.presence, drawing.presence)

    // Going by number: what is typed after the colon, and where you were.
    property bool counting: false
    property string typed: ""
    property var leaving: null
    // What is typed, as far as there is something like it.
    readonly property string hoped: {
        let wanted = layout.address(typed);

        while (wanted.length > 0 && !addresses.some(one => one.startsWith(wanted)))
            wanted = wanted.slice(0, -1);
        return wanted;
    }
    readonly property var addresses: family.length === nodes.length ? layout.addresses(nodes, family) : []

    // Dotted lines: all of them, [{from, to, say}], and the ones that touch where you are, each
    // with its two ends as far as you can see them.
    readonly property var links: nodes.reduce((all, node, id) => all.concat((node.links || []).map(link => ({ from: id, to: link.to, say: link.say }))), [])
    property var ties: []
    property var boxes: []
    property var gaps: []
    // The link you took last at a node, and the one that leads back from where it brought you.
    property var taken: ({})
    property var back: null

    // The place of each topic in the file, as a bead on its branch.
    property bool numbered: false
    // A new map draws itself once in the order it is read: 0 only the title, 1 all of it.
    property real unrolled: 1
    readonly property int topics: family.length > 0 ? family[0].children.length : 0

    // The code beside an open diagram.
    property bool coded: false

    signal numberedPicked(bool numbered)
    signal codedPicked(bool coded)
    signal closeRequested
    // An entry of KipTheme.markdownOpeners, for this file.
    signal openRequested(var option)
    signal linked(string target)
    signal backRequested
    signal editRequested
    // The same file on the drum, at the place you are at.
    signal readRequested(var place)

    focus: true
    clip: true

    ByMyMindLayout {
        id: layout
    }

    ByMyMindSearch {
        id: seeker
    }

    Core.SamePlace {
        id: same
    }

    // Lets you finish the word before the map starts to move.
    Timer {
        id: landing

        interval: 220
        onTriggered: rootByMyMindBody.land(seeker.nearest(rootByMyMindBody.found.hits, rootByMyMindBody.before.id))
    }

    // 12 begins with a 1: no need to go there on the way.
    Timer {
        id: stepping

        interval: 180
        onTriggered: rootByMyMindBody.step()
    }

    Behavior on eyeX {
        enabled: rootByMyMindBody.gliding && rootByMyMindBody.lively
        NumberAnimation { duration: rootByMyMindBody.st.glideDuration; easing.type: Easing.InOutCubic }
    }
    Behavior on eyeY {
        enabled: rootByMyMindBody.gliding && rootByMyMindBody.lively
        NumberAnimation { duration: rootByMyMindBody.st.glideDuration; easing.type: Easing.InOutCubic }
    }
    Behavior on zoom {
        enabled: rootByMyMindBody.gliding && rootByMyMindBody.lively
        NumberAnimation { duration: rootByMyMindBody.st.glideDuration; easing.type: Easing.InOutCubic }
    }

    NumberAnimation {
        id: unroll

        target: rootByMyMindBody
        property: "unrolled"
        from: 0
        to: 1
        duration: Math.min(1900, 700 + rootByMyMindBody.topics * 90)
    }

    onNodesChanged: begin()
    onWidthChanged: Qt.callLater(look, true)
    onHeightChanged: Qt.callLater(look, true)
    Component.onCompleted: begin()

    Timer {
        id: settle

        interval: 60
        onTriggered: rootByMyMindBody.lively = true
    }

    // Drag to move, wheel to come nearer. Two fingers on a touchpad move.
    DragHandler {
        id: drag

        enabled: rootByMyMindBody.softness === 0
        property point from

        target: null
        onActiveChanged: {
            rootByMyMindBody.gliding = false;
            from = Qt.point(rootByMyMindBody.eyeX, rootByMyMindBody.eyeY);
        }
        onTranslationChanged: {
            if (!active)
                return;
            rootByMyMindBody.eyeX = from.x - translation.x / rootByMyMindBody.zoom;
            rootByMyMindBody.eyeY = from.y - translation.y / rootByMyMindBody.zoom;
        }
    }

    WheelHandler {
        enabled: rootByMyMindBody.softness === 0
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const body = rootByMyMindBody;

            body.gliding = false;
            if (event.pixelDelta.y !== 0 && !(event.modifiers & Qt.ControlModifier) || event.pixelDelta.x !== 0) {
                body.eyeX -= event.pixelDelta.x / body.zoom;
                body.eyeY -= event.pixelDelta.y / body.zoom;
                return;
            }
            // What is under the pointer stays there.
            const nearer = Math.max(0.15, Math.min(2.5, body.zoom * Math.pow(1.0015, event.angleDelta.y)));
            const shift = 1 / body.zoom - 1 / nearer;
            body.eyeX += (event.x - body.width / 2) * shift;
            body.eyeY += (event.y - body.height / 2) * shift;
            body.zoom = nearer;
        }
    }

    // As big as the screen, so it can go soft behind the help; `world` itself has no size.
    Item {
        id: page

        anchors.fill: parent
        layer.enabled: rootByMyMindBody.softness > 0
        layer.effect: QySoften {
            amount: rootByMyMindBody.softness
            // A diagram has no pane of its own, so the map leaves it the page.
            kept: drawing.showing ? 0 : 0.5
        }
    }

    Item {
        id: world

        parent: page
        x: rootByMyMindBody.width / 2 - rootByMyMindBody.eyeX * scale
        y: rootByMyMindBody.height / 2 - rootByMyMindBody.eyeY * scale
        scale: rootByMyMindBody.zoom
        transformOrigin: Item.TopLeft

        Repeater {
            id: garden

            model: rootByMyMindBody.kin.length

            ByMyMindNode {
                id: leaf

                required property int index
                readonly property int topic: rootByMyMindBody.topicOf(index)

                st: rootByMyMindBody.st
                search: seeker
                geometry: layout
                query: rootByMyMindBody.found.glow[index] === 2 ? rootByMyMindBody.query : ""
                calling: !opened && rootByMyMindBody.found.below[index] > 0
                node: rootByMyMindBody.nodes[index] || ({ kind: "text", text: "", hints: [], count: 0 })
                kin: rootByMyMindBody.kin[index] || ({ parent: -1, children: [], depth: 0, side: 0 })
                stem: kin.parent >= 0 ? garden.itemAt(kin.parent) : null
                lane: rootByMyMindBody.laneOf(index)
                crowd: rootByMyMindBody.brothersOf(index).length
                rightRim: rootByMyMindBody.rimOf(index, 1)
                leftRim: rootByMyMindBody.rimOf(index, -1)
                order: stem ? stem.kin.children.indexOf(index) : 0
                hue: rootByMyMindBody.hueOf(index)
                shown: rootByMyMindBody.seen[index] === true
                opened: rootByMyMindBody.isOpen(index)
                spot: rootByMyMindBody.spots[index] || Qt.point(0, 0)
                current: rootByMyMindBody.current === index
                nearness: rootByMyMindBody.nearnessOf(index)
                lively: rootByMyMindBody.lively
                presence: rootByMyMindBody.entrance.shown(Math.min(kin.depth, 2))
                arrived: rootByMyMindBody.arrivedOf(topic)
                number: rootByMyMindBody.addresses[index] || ""
                numbered: rootByMyMindBody.numbered && kin.depth === 1 && !node.intro
                counted: rootByMyMindBody.counting
                possible: number.startsWith(rootByMyMindBody.hoped)
                turn: topic
                tied: rootByMyMindBody.links.some(link => link.from === index || link.to === index)
                tieHue: tied ? rootByMyMindBody.hueOf(rootByMyMindBody.farEnd(rootByMyMindBody.links.find(link => link.from === index || link.to === index), index)) : hue

                onWidthChanged: Qt.callLater(rootByMyMindBody.arrange)
                onHeightChanged: Qt.callLater(rootByMyMindBody.arrange)
                onSayWidthChanged: Qt.callLater(rootByMyMindBody.arrange)
                onSayHeightChanged: Qt.callLater(rootByMyMindBody.arrange)
                onNumberWidthChanged: Qt.callLater(rootByMyMindBody.arrange)
                onPicked: rootByMyMindBody.pick(index)
                onLinked: target => rootByMyMindBody.linked(target)
                onPictured: {
                    rootByMyMindBody.go(index);
                    rootByMyMindBody.lookAt(index);
                }
            }
        }

        Repeater {
            id: lines

            model: rootByMyMindBody.typing || rootByMyMindBody.counting || rootByMyMindBody.outlined ? [] : rootByMyMindBody.ties

            ByMyMindLink {
                required property var modelData
                required property int index

                st: rootByMyMindBody.st
                geometry: layout
                fading: rootByMyMindBody.zen && rootByMyMindBody.current > 0
                backwards: modelData.back
                rank: index
                gaps: rootByMyMindBody.gaps
                boxes: rootByMyMindBody.boxes
                from: rootByMyMindBody.boxes.find(box => box.id === modelData.start) || null
                to: rootByMyMindBody.boxes.find(box => box.id === modelData.end) || null
                fromHue: rootByMyMindBody.hueOf(modelData.link.from)
                toHue: rootByMyMindBody.hueOf(modelData.link.to)
                // Where it goes, when you cannot see that.
                say: [modelData.link.say, fading || modelData.folded ? (modelData.back ? "← " : "→ ") + modelData.name : ""].filter(words => words).join("<br>")
                onGapChanged: Qt.callLater(rootByMyMindBody.collect)
                onPicked: rootByMyMindBody.follow(modelData.link)
            }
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
        // Only until you walk; after that it would lie on the map.
        opacity: (1 - rootByMyMindBody.softness) * rootByMyMindBody.entrance.shown(2) * (rootByMyMindBody.complaint || (rootByMyMindBody.outlined || rootByMyMindBody.current === 0 && !finder.shown && !rootByMyMindBody.counting) ? 1 : 0)
        text: rootByMyMindBody.complaint || (rootByMyMindBody.outlined ? "arrows walk  ·  enter  go there  ·  t or esc  back" : "arrows walk  ·  enter opens  ·  t contents  ·  / search" + (rootByMyMindBody.service.trail.length > 0 ? "  ·  backspace goes back" : "") + "  ·  f1 all keys  ·  esc")
        color: rootByMyMindBody.complaint ? rootByMyMindBody.st.errorColor : rootByMyMindBody.st.faintColor
        font.pixelSize: rootByMyMindBody.st.hintPixelSize
    }
    ByMyMindFinder {
        id: finder

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 26
        st: rootByMyMindBody.st
        typing: rootByMyMindBody.typing
        shown: rootByMyMindBody.typing || rootByMyMindBody.query.length > 0
        hit: rootByMyMindBody.hit
        count: rootByMyMindBody.found.hits.length

        onEdited: words => rootByMyMindBody.seek(words)
        onStepped: step => rootByMyMindBody.next(step)
        onAccepted: rootByMyMindBody.accept()
        onCancelled: rootByMyMindBody.giveUp()
    }

    ByMyMindFinder {
        id: counter

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 26
        st: rootByMyMindBody.st
        sign: ":"
        typing: rootByMyMindBody.counting
        shown: rootByMyMindBody.counting
        told: rootByMyMindBody.choices(rootByMyMindBody.typed)
        validator: RegularExpressionValidator {
            regularExpression: /[0-9.,]*/
        }

        onEdited: words => {
            rootByMyMindBody.typed = words;
            stepping.restart();
        }
        onAccepted: rootByMyMindBody.arrive()
        onCancelled: rootByMyMindBody.turnBack()
    }

    ByMyMindHelp {
        id: help

        anchors.fill: parent
        st: rootByMyMindBody.st
    }

    KipOpenWith {
        id: openWith

        anchors.fill: parent
        kipTheme: rootByMyMindBody.st.kip
        iconFontFamily: rootByMyMindBody.st.codeFamily
        path: rootByMyMindBody.service.map ? rootByMyMindBody.service.map.path : ""
        here: "bymymind"
        onPicked: option => {
            // The drum opens at the node you are at, and from nvim you come back here.
            if (option.id === "bymyheart")
                rootByMyMindBody.readRequested(rootByMyMindBody.placeOf(rootByMyMindBody.current));
            else if (option.id === "default")
                rootByMyMindBody.editRequested();
            else
                rootByMyMindBody.openRequested(option);
        }
    }

    QyPictureView {
        id: view

        anchors.fill: parent
        st: rootByMyMindBody.st
    }

    QyDiagramView {
        id: drawing

        anchors.fill: parent
        st: rootByMyMindBody.st
        coded: rootByMyMindBody.coded

        onCodedPicked: coded => rootByMyMindBody.codedPicked(coded)
    }

    readonly property string complaint: service.error || (service.map ? service.map.problems.join("\n") : "")

    Keys.onPressed: event => {
        const step = { [Qt.Key_Up]: -1, [Qt.Key_K]: -1, [Qt.Key_Down]: 1, [Qt.Key_J]: 1 }[event.key];
        const way = { [Qt.Key_Left]: -1, [Qt.Key_H]: -1, [Qt.Key_Right]: 1, [Qt.Key_L]: 1 }[event.key];

        event.accepted = true;
        if (event.key === Qt.Key_F1) {
            help.open();
            return;
        }
        if (event.key === Qt.Key_O && event.modifiers === Qt.ControlModifier) {
            openWith.open();
            return;
        }
        if (typing || counting)
            return;
        if (event.key === Qt.Key_T && nodes.length > 0) {
            if (outlined)
                shutContents();
            else
                openContents();
            return;
        }
        if (outlined) {
            if (event.key === Qt.Key_Escape) {
                shutContents();
                return;
            }
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                choose(current);
                return;
            }
            // These are about the whole map, so they get it back first.
            if (event.text === "/" || event.text === ":" || [Qt.Key_A, Qt.Key_Z, Qt.Key_G].includes(event.key))
                shutContents();
        }
        if (event.key === Qt.Key_Escape && query.length > 0)
            forget();
        else if (event.key === Qt.Key_Escape && zen)
            toggleZen();
        else if (event.key === Qt.Key_Escape)
            closeRequested();
        else if (event.key === Qt.Key_Backspace)
            backRequested();
        else if (event.key === Qt.Key_E)
            editRequested();
        else if (nodes.length === 0)
            return;
        else if (event.text === "/")
            startSearch();
        else if (event.text === ":")
            count();
        else if (event.key === Qt.Key_N && query.length > 0)
            next(event.modifiers & Qt.ShiftModifier ? -1 : 1);
        else if (event.key === Qt.Key_M)
            readRequested(placeOf(current));
        else if (step !== undefined)
            go(layout.neighbour(kin, seen, current, step));
        else if (way !== undefined)
            walk(way);
        else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)
            go(layout.nextTopic(kin, current, event.key === Qt.Key_Tab ? 1 : -1));
        else if (event.key === Qt.Key_O && event.modifiers === Qt.NoModifier)
            numberedPicked(!numbered);
        else if (event.key === Qt.Key_I)
            lookAt(current);
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            // Nothing to unfold, so it can only mean the picture, or the diagram.
            if (kin[current].children.length === 0)
                lookAt(current);
            else
                pick(current);
        }
        else if (event.key === Qt.Key_G)
            follow(null);
        else if (event.key === Qt.Key_A)
            widen();
        else if (event.key === Qt.Key_F)
            whole();
        else if (event.key === Qt.Key_Z)
            toggleZen();
        else
            event.accepted = false;
    }

    function farEnd(link, id) {
        return link.from === id ? link.to : link.from;
    }

    // Folded away: then the nearest above it that you can see.
    function standIn(id) {
        while (id > 0 && !seen[id])
            id = nodes[id].parent;
        return id;
    }

    function tie() {
        const found = [];

        for (const link of links.filter(link => link.from === current || link.to === current)) {
            const start = standIn(link.from);
            const end = standIn(link.to);
            const far = farEnd(link, current);

            if (start !== end)
                found.push({ link: link, start: start, end: end, back: link.to === current, folded: !seen[far], name: nodes[far].brief || nodes[far].text });
        }
        const around = found.length === 0 ? [] : spots.reduce((all, spot, id) => {
            const box = seen[id] ? garden.itemAt(id) : null;

            if (box) {
                all.push({ id: id, x: spot.x, y: spot.y, width: box.width, height: box.height, side: kin[id].side, open: isOpen(id) && kin[id].children.length > 0 });
                if (box.sayWidth > 0)
                    all.push({ id: -1, x: kin[id].side > 0 ? spot.x - box.sayWidth : spot.x + box.width, y: spot.y + box.height / 2 - box.sayHeight, width: box.sayWidth, height: box.sayHeight });
            }
            return all;
        }, []);
        // The same lines stay, and do not fade in again.
        if (JSON.stringify(around) !== JSON.stringify(boxes))
            boxes = around;
        if (JSON.stringify(found) !== JSON.stringify(ties))
            ties = found;
    }

    function collect() {
        const found = [];

        for (let at = 0; at < lines.count; at++) {
            const gap = lines.itemAt(at)?.gap;

            if (gap)
                found.push(gap);
        }
        gaps = found;
    }

    // To the other end of a dotted line, unfolded if it must be. The same key leads back, and
    // after that it takes the next line.
    function follow(link) {
        const here = links.filter(link => link.from === current || link.to === current);
        const from = current;

        if (here.length === 0)
            return;
        const returning = link === null && back !== null && back.at === from;
        const wanted = link || (returning ? back.link : here[(here.indexOf(taken[from]) + 1) % here.length]);
        const to = farEnd(wanted, from);

        taken[from] = wanted;
        back = returning ? null : { at: to, link: wanted };
        service.opened = openedTo(to, service.opened);
        go(to);
    }

    function topicOf(id) {
        if (id === 0 || id >= family.length)
            return -1;
        while (id >= 0 && family[id].parent > 0)
            id = family[id].parent;
        return family[0].children.indexOf(id);
    }

    // How far a topic, and all that hangs on it, has come while the map draws itself.
    function arrivedOf(topic) {
        return topic < 0 || unrolled === 1 ? 1 : Math.max(0, Math.min(1, (unrolled * (topics + 3) - topic) / 4));
    }

    // On the same side, itself included, the topmost first.
    function brothersOf(id) {
        if (id === 0 || id >= kin.length)
            return [];
        return layout.topDown(kin, kin[id].parent, kin[id].side);
    }

    // What the file says, or else the place of its topic on the wheel.
    function hueOf(id) {
        const named = layout.colourOf(nodes, id, Object.keys(st.hues.named));
        const topic = topicOf(id);

        return named ? st.hues.byName(named) : topic < 0 ? st.accentColor : st.topicColor(topic, family[0].children.length);
    }

    // The colours a frame side runs between; one branch needs no frame.
    function rimOf(id, side) {
        if (id >= kin.length)
            return [];
        const children = layout.topDown(kin, id, side);
        if (children.length < 2)
            return [];
        return [children[0], children[children.length - 1]].map(hueOf);
    }

    function laneOf(id) {
        if (id === 0 || id >= kin.length)
            return 0;
        const brothers = brothersOf(id);
        return brothers.indexOf(id) - (brothers.length - 1) / 2;
    }

    function isOpen(id) {
        if (outline)
            return id < kin.length && kin[id].children.length > 0;
        // Null for a moment, when another map is on its way.
        return id === 0 || id < nodes.length && service.opened !== null && service.opened[nodes[id].key] === true;
    }

    // Beside the thread it is quieter, but the brothers of where you are stay readable.
    function nearnessOf(id) {
        // You read all of a table of contents.
        if (outlined)
            return current === 0 || id >= nodes.length || layout.related(nodes, id, current) ? 1 : 0.7;
        // While you search only the hits count, and the threads that lead to them.
        if (found.hits.length > 0)
            return [-0.3, 0.6, 1][found.glow[id]] || 0;
        // The way back stays a little easier to see than the rest.
        if (zen && current > 0 && id < nodes.length && current < nodes.length && !layout.under(nodes, id, current))
            return layout.under(nodes, current, id) ? -0.38 : -0.52;
        if (current === 0 || id >= nodes.length || current >= nodes.length || layout.related(nodes, id, current))
            return 1;
        if (ties.some(one => one.start === id || one.end === id))
            return 1;
        return nodes[id].parent === nodes[current].parent ? 0.75 : 0.25;
    }

    // A map arrives: as you left it, or with what its hints say.
    function begin() {
        // Not when you come for one place: that one should be there.
        const fresh = service.opened === null && !service.wanted;

        lively = false;
        settle.stop();
        if (service.opened === null) {
            const opened = {};
            // A small file has nothing to hide.
            const small = nodes.length <= 26;
            for (const node of nodes) {
                if (node.count > 0 && !node.hints.includes("fold") && (small || node.hints.includes("open")))
                    opened[node.key] = true;
            }
            service.opened = opened;
        }
        ties = [];
        taken = {};
        back = null;
        outlined = false;
        family = layout.family(nodes);
        query = "";
        typing = false;
        stepping.stop();
        counting = false;
        typed = "";
        zen = false;
        library = [];
        found = seeker.find(nodes, library, "");
        arriveAt(service.wanted);
        if (nodes.length > 0)
            service.wanted = null;
        current = Math.max(0, nodes.findIndex(node => node.key === service.currentKey));
        // Edited away or folded: start from the nearest thing that is there.
        while (current > 0 && !layout.seen(nodes, service.opened)[current])
            current = nodes[current].parent;
        arrange();
        look(true);
        settle.restart();
        if (fresh && nodes.length > 1) {
            unroll.restart();
        } else {
            unroll.stop();
            unrolled = 1;
        }
    }

    // Where you are, in words both pages know: {heading, words}. See core/SamePlace.qml.
    function placeOf(id) {
        let above = id;

        while (above > 0 && nodes[above].kind !== "heading")
            above = nodes[above].parent;
        return { heading: above > 0 ? nodes[above].plain : "", words: id > 0 && above !== id ? [nodes[id].plain] : [] };
    }

    // Coming from the drum: what you were reading, unfolded and in the middle.
    function arriveAt(place) {
        if (!place || nodes.length === 0)
            return;
        const section = Math.max(0, same.heading(nodes.map(node => node.kind === "heading" ? node.plain : ""), place.heading));
        const texts = nodes.map(node => seeker.words(node.text + (node.note ? " " + node.note : "")));
        let id = section;

        for (const words of place.words) {
            const found = same.find(texts, seeker.foldAll(same.squash(words)), section, false);

            if (found >= 0) {
                id = found;
                break;
            }
        }
        if (id > 0)
            service.opened = openedTo(id, Object.assign({}, service.opened, { [nodes[id].key]: true }));
        service.currentKey = nodes[id].key;
    }

    function openedTo(id, opened) {
        const next = Object.assign({}, opened);

        for (let above = nodes[id].parent; above > 0; above = nodes[above].parent)
            next[nodes[above].key] = true;
        return next;
    }

    // `t`: the same map with only its headings. Your folds stay as they are behind it.
    function openContents() {
        forget();
        zen = false;
        leaving = { id: current, opened: service.opened };
        outlined = true;
        let id = current;
        while (id > 0 && !outline.seen[id])
            id = nodes[id].parent;
        go(id);
        Qt.callLater(whole);
    }

    function shutContents() {
        outlined = false;
        go(leaving.id);
    }

    // To a heading, unfolded, in the whole map.
    function choose(id) {
        outlined = false;
        service.opened = id === 0 ? leaving.opened : Object.assign(openedTo(id, leaving.opened), { [nodes[id].key]: true });
        go(id);
    }

    // ":" and a number. The map goes along while you type.
    function count() {
        forget();
        leaving = { id: current, opened: service.opened };
        typed = "";
        counting = true;
        counter.start();
    }

    // To what is typed so far; a dot behind it unfolds it, so you see how it goes on. A number
    // that is not there moves nothing.
    function step() {
        stepping.stop();
        const wanted = layout.address(typed);
        const id = wanted.length === 0 ? leaving.id : addresses.indexOf(wanted);

        if (id < 0)
            return;
        const opened = openedTo(id, leaving.opened);
        if (wanted.length > 0 && /[.,]$/.test(typed))
            opened[nodes[id].key] = true;
        service.opened = opened;
        go(id);
    }

    // What can come next.
    function choices(typed) {
        const whole = layout.address(typed);
        const last = /[.,]$/.test(typed) || whole.length === 0 ? "" : whole.split(".").pop();
        const above = last.length === 0 ? whole : whole.split(".").slice(0, -1).join(".");
        const parent = above.length === 0 ? 0 : addresses.indexOf(above);

        if (parent < 0 || parent >= kin.length)
            return "not here";
        const below = kin[parent].children.filter(id => !nodes[id]?.intro).length;
        const range = below === 0 ? "nothing in here" : below === 1 ? "only 1" : "1 to " + below;
        return last.length === 0 ? range : addresses.includes(whole) ? "enter stays" : "not here, " + range;
    }

    // Enter: you are there.
    function arrive() {
        const wanted = layout.address(typed);

        if (!addresses.includes(wanted) || wanted.length === 0) {
            turnBack();
            return;
        }
        step();
        counting = false;
        forceActiveFocus();
    }

    function turnBack() {
        stepping.stop();
        counting = false;
        service.opened = leaving.opened;
        go(leaving.id);
        forceActiveFocus();
    }

    function startSearch() {
        if (library.length !== nodes.length)
            library = nodes.map(node => seeker.words([node.text, node.note, node.say].filter(words => words).join(" ")));
        before = { id: current, opened: service.opened };
        seek("");
        typing = true;
        finder.start();
    }

    function seek(words) {
        query = words.trim().length > 0 ? words : "";
        found = seeker.find(nodes, library, query);
        hit = seeker.nearest(found.hits, before.id);
        if (query.length === 0 || found.hits.length === 0) {
            landing.stop();
            service.opened = before.opened;
            go(before.id);
        } else {
            landing.restart();
        }
    }

    // Every branch with a hit unfolds, and so does the hit you are on. One letter is in
    // nearly everything, so it opens only the way to the nearest.
    function land(which) {
        landing.stop();
        hit = which;
        const here = found.hits[which];
        const shown = query.trim().length > 1 ? found.hits : [here];
        service.opened = Object.assign(shown.reduce((opened, id) => openedTo(id, opened), before.opened), { [nodes[here].key]: true });
        go(found.hits[which]);
    }

    function next(step) {
        if (found.hits.length > 0)
            land((hit + step + found.hits.length) % found.hits.length);
    }

    // Enter: you are there. The marks stay until Escape, and n goes on.
    function accept() {
        if (found.hits.length === 0) {
            giveUp();
            return;
        }
        if (landing.running)
            land(hit);
        typing = false;
        forceActiveFocus();
    }

    function giveUp() {
        const back = before;

        forget();
        service.opened = back.opened;
        go(back.id);
    }

    function forget() {
        landing.stop();
        query = "";
        found = seeker.find(nodes, library, "");
        typing = false;
        forceActiveFocus();
    }

    function arrange() {
        seen = outline ? outline.seen : layout.seen(nodes, service.opened || {});
        // The boxes that just appeared are made by the line above, so they have a size now.
        spots = layout.place(kin, seen, id => garden.itemAt(id) || ({ width: 0, height: 0 }));
        tie();
        if (gliding || !lively)
            look(false);
    }

    function go(id) {
        current = id;
        service.currentKey = nodes[id].key;
        gliding = true;
        Qt.callLater(arrange);
    }

    // Outward opens, inward leads back to the parent. From the title: to that side.
    function walk(way) {
        const here = kin[current];

        if (current !== 0 && way !== here.side) {
            go(here.parent);
            return;
        }
        const children = layout.topDown(kin, current, way);
        if (children.length === 0)
            return;
        if (!isOpen(current))
            unfold(current);
        // The middle one is the nearest to where the branch starts.
        go(children[Math.floor((children.length - 1) / 2)]);
    }

    // The small round picture of a node, big; or the diagram of a code block.
    function lookAt(id) {
        const box = garden.itemAt(id);

        if (box && box.round && nodes[id].diagram)
            drawing.open(nodes[id].diagram, box.round);
        else if (box && box.round)
            view.open(nodes[id].pictures, box.round);
    }

    function pick(id) {
        if (outlined) {
            choose(id);
            return;
        }
        if (id !== 0 && kin[id].children.length > 0) {
            if (!isOpen(id))
                unfold(id);
            else if (current === id)
                service.opened = Object.assign({}, service.opened, { [nodes[id].key]: false });
        }
        go(id);
    }

    // You follow one thread: its brothers fold, unless you asked for everything.
    function unfold(id) {
        const opened = Object.assign({}, service.opened);

        if (!service.wide && nodes.length > 26) {
            for (const brother of kin[kin[id].parent].children)
                opened[nodes[brother].key] = nodes[brother].hints.includes("open");
        }
        opened[nodes[id].key] = true;
        service.opened = opened;
    }

    function widen() {
        const opened = {};

        service.wide = !service.wide;
        for (const node of nodes) {
            if (node.count > 0)
                opened[node.key] = service.wide;
        }
        service.opened = opened;
        go(0);
    }

    function toggleZen() {
        zen = !zen;
        // There should be something to look at.
        if (zen && current > 0 && kin[current].children.length > 0 && !isOpen(current))
            unfold(current);
        gliding = true;
        arrange();
        look(true);
    }

    function whole() {
        zen = false;
        gliding = true;
        frame(shownIds(), outlined ? 0.5 : 0.12, true);
    }

    function shownIds() {
        return seen.map((shown, id) => shown ? id : -1).filter(id => id >= 0);
    }

    // The current node with its parent and what is open below it. At the title: all of it.
    function look(always) {
        if (nodes.length === 0 || spots.length !== nodes.length)
            return;
        if (outlined) {
            frame(shownIds(), 0.5, always);
            return;
        }
        const wanted = [];
        for (let id = 0; id < nodes.length; id++) {
            if (seen[id] && (current === 0 || !zen && id === kin[current].parent || layout.under(nodes, id, current)))
                wanted.push(id);
        }
        // The other ends of its dotted lines too, unless everything gets too small to read.
        const far = zen || current === 0 ? [] : ties.reduce((all, one) => all.concat(one.start, one.end), []);
        const room = bounds(wanted.concat(far));
        if (far.length > 0 && Math.min((width - st.margin * 2) / (room.right - room.left), (height - st.margin * 2) / (room.bottom - room.top)) >= 0.55)
            frame(wanted.concat(far), 0.55, always);
        else
            frame(wanted, current === 0 || zen ? 0.3 : 0.7, always || zen || current === 0);
    }

    function bounds(ids) {
        const found = { left: Infinity, right: -Infinity, top: Infinity, bottom: -Infinity };

        for (const id of ids) {
            const box = garden.itemAt(id);
            if (!box)
                continue;
            found.left = Math.min(found.left, spots[id].x);
            found.right = Math.max(found.right, spots[id].x + box.width);
            found.top = Math.min(found.top, spots[id].y);
            found.bottom = Math.max(found.bottom, spots[id].y + box.height);
        }
        return found;
    }

    // Moves only when it must: an eye that jumps with every key is an eye that hurts.
    function frame(ids, least, always) {
        const { left, right, top, bottom } = bounds(ids);

        if (left > right || width <= 0 || height <= 0)
            return;

        const roomX = width - st.margin * 2;
        const roomY = height - st.margin * 2;
        const inside = zoom >= least && left >= eyeX - roomX / 2 / zoom && right <= eyeX + roomX / 2 / zoom && top >= eyeY - roomY / 2 / zoom && bottom <= eyeY + roomY / 2 / zoom;

        if (inside && !always)
            return;
        // Not read back from `zoom`: that one is still on its way there.
        const goal = Math.max(least, Math.min(zen && current > 0 ? 2 : 1.25, roomX / (right - left), roomY / (bottom - top)));
        zoom = goal;

        // More than fits: then you, not the middle of it.
        const here = garden.itemAt(current);
        const fits = (bottom - top) * goal <= roomY + 1 && (right - left) * goal <= roomX + 1;
        eyeX = fits || !here ? (left + right) / 2 : spots[current].x + here.width / 2 + kin[current].side * roomX / 5 / goal;
        eyeY = fits || !here ? (top + bottom) / 2 : spots[current].y + here.height / 2;
    }
}
