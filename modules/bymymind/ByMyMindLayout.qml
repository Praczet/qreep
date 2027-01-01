import QtQuick

// Where everything on the map goes. The title is in the middle at 0, 0; topics are to its
// right from top to bottom, then to its left from bottom to top: they go round like a clock.
// What hangs on a topic is always read downwards, on either side.
//
// No Quickshell in here, so qmltestrunner can load it: tests/tst_bymymind_layout.qml.
QtObject {
    id: rootByMyMindLayout

    // Room between a node and its children, and between neighbours, by the depth of the children.
    property var reach: [0, 120, 76, 56]
    property var gaps: [0, 34, 13, 9]

    function byDepth(list, depth) {
        return list[Math.min(depth, list.length - 1)];
    }

    // [{parent, children, depth, side}], one per node. Side: 1 right, -1 left, 0 the title.
    // A topic keeps its side whatever is open: a map you know should not swap halves.
    function family(nodes) {
        const found = nodes.map(node => ({ parent: node.parent, children: [], depth: 0, side: 0 }));

        for (let id = 1; id < nodes.length; id++) {
            found[id].depth = found[nodes[id].parent].depth + 1;
            found[nodes[id].parent].children.push(id);
        }
        if (nodes.length === 0)
            return found;

        const free = found[0].children.filter(id => !hinted(nodes[id], "left") && !hinted(nodes[id], "right"));
        const right = found[0].children.filter(id => hinted(nodes[id], "right")).length;
        const half = Math.max(0, Math.ceil(found[0].children.length / 2) - right);

        for (let id = 1; id < nodes.length; id++) {
            if (nodes[id].parent !== 0)
                found[id].side = found[nodes[id].parent].side;
            else if (hinted(nodes[id], "left"))
                found[id].side = -1;
            else if (hinted(nodes[id], "right"))
                found[id].side = 1;
            else
                found[id].side = free.indexOf(id) < half ? 1 : -1;
        }
        return found;
    }

    // The children of a node on one side, the topmost first.
    function topDown(kin, id, side) {
        const found = kin[id].children.filter(child => kin[child].side === side);

        return id === 0 && side < 0 ? found.reverse() : found;
    }

    function hinted(node, hint) {
        return node.hints.includes(hint);
    }

    // The colour a node has from a hint: its own, or else the nearest one above it. "" for none.
    function colourOf(nodes, id, colours) {
        while (id >= 0 && id < nodes.length) {
            const own = nodes[id].hints.find(hint => colours.includes(hint));

            if (own)
                return own;
            id = nodes[id].parent;
        }
        return "";
    }

    // What you can see: a node whose every ancestor is open. The title is always open.
    function seen(nodes, opened) {
        const found = [];

        for (let id = 0; id < nodes.length; id++) {
            const parent = nodes[id].parent;

            found.push(parent < 0 || found[parent] && (parent === 0 || opened[nodes[parent].key] === true));
        }
        return found;
    }

    // [{x, y}], the top left corner of every box. `size(id)` gives {width, height} of a seen
    // one, and when its branch says something, how long and how high that is: {sayWidth, sayHeight}. A folded node waits, without a size, at the edge of the one it will grow out of.
    function place(kin, seenNodes, size) {
        const spots = kin.map(() => null);
        const tall = kin.map(() => 0);

        if (kin.length === 0)
            return spots;

        const stack = (ids, depth) => ids.reduce((sum, id) => sum + tall[id], 0) + byDepth(gaps, depth) * Math.max(0, ids.length - 1);
        const visible = id => kin[id].children.filter(child => seenNodes[child]);

        for (let id = kin.length - 1; id > 0; id--) {
            if (seenNodes[id])
                tall[id] = Math.max(size(id).height, (size(id).sayHeight || 0) * 2, stack(visible(id), kin[id].depth + 1));
        }

        const put = (ids, side, edge, middle, depth) => {
            let top = middle - stack(ids, depth) / 2;

            for (const id of ids) {
                const box = size(id);
                const far = byDepth(reach, depth) + (box.sayWidth || 0);

                spots[id] = Qt.point(side > 0 ? edge + far : edge - far - box.width, top + tall[id] / 2 - box.height / 2);
                put(visible(id), side, side > 0 ? spots[id].x + box.width : spots[id].x, top + tall[id] / 2, depth + 1);
                top += tall[id] + byDepth(gaps, depth);
            }
        };

        const title = size(0);
        spots[0] = Qt.point(-title.width / 2, -title.height / 2);
        for (const side of [1, -1])
            put(topDown(kin, 0, side), side, side * title.width / 2, 0, 1);

        // Parents come before children, so a hidden one always finds its parent settled.
        for (let id = 1; id < kin.length; id++) {
            if (spots[id] !== null)
                continue;
            const parent = kin[id].parent;
            const box = seenNodes[parent] ? size(parent) : { width: 0, height: 0 };
            spots[id] = Qt.point(spots[parent].x + (kin[id].side > 0 ? box.width : 0), spots[parent].y + box.height / 2);
        }
        return spots;
    }

    // How far a rounded frame has curved in, `y` below its top or above its bottom. The corner
    // is the curve ByMyMindRim draws, so a branch that leaves there still touches it.
    function curvedIn(y, height, corner) {
        const near = Math.max(0, Math.min(y, height - y));

        return near < corner ? corner * Math.pow(1 - Math.sqrt(near / corner), 2) : 0;
    }

    // The next one up or down: the same side and depth, whoever its parent is. Past the last
    // topic it goes straight across to the other side, so the clock has no end.
    function neighbour(kin, seenNodes, id, step) {
        const side = kin[id].side;
        const column = way => {
            let found = [0];

            for (let depth = 0; depth < kin[id].depth; depth++)
                found = found.reduce((all, one) => all.concat(topDown(kin, one, way)), []);
            return found.filter(one => seenNodes[one]);
        };
        const here = column(side);
        const next = here[here.indexOf(id) + step];

        if (id === 0 || next !== undefined)
            return next || id;
        const across = kin[id].depth === 1 ? column(-side) : [];
        return across.length === 0 ? id : across[step > 0 ? across.length - 1 : 0];
    }

    // The next topic the way the file tells it, from wherever you are, and round again.
    function nextTopic(kin, id, step) {
        const topics = kin.length > 0 ? kin[0].children : [];

        if (topics.length === 0)
            return id;
        while (id > 0 && kin[id].parent > 0)
            id = kin[id].parent;
        const at = topics.indexOf(id);
        return topics[at < 0 ? (step > 0 ? 0 : topics.length - 1) : (at + step + topics.length) % topics.length];
    }

    // Is `id` on the thread of `current`: above it, below it, or itself?
    function related(nodes, id, current) {
        return under(nodes, id, current) || under(nodes, current, id);
    }

    // Is `id` somewhere below `top`, or `top` itself?
    function under(nodes, id, top) {
        while (id > top)
            id = nodes[id].parent;
        return id === top;
    }
}
