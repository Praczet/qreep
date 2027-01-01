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

    // Only the headings, and what they hang on. A file without any keeps its topics, and what has
    // something below it. {kin, seen}: the same family without the others.
    function outline(nodes, kin) {
        const headed = nodes.some((node, id) => id > 0 && node.kind === "heading");
        const kept = nodes.map((node, id) => id === 0 || (headed ? node.kind === "heading" : kin[id].depth === 1 || kin[id].children.length > 0));

        for (let id = nodes.length - 1; id > 0; id--) {
            if (kept[id])
                kept[nodes[id].parent] = true;
        }
        return { seen: kept, kin: kin.map(one => Object.assign({}, one, { children: one.children.filter(child => kept[child]) })) };
    }

    // [{x, y}], the top left corner of every box. `size(id)` gives {width, height} of a seen
    // one, and when its branch says something, how long and how high that is: {sayWidth, sayHeight}.
    // A long number on a short branch needs its `numberWidth`. A folded node waits, without a size, at the edge of the one it will grow out of.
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
                const far = Math.max(byDepth(reach, depth) + (box.sayWidth || 0), box.numberWidth || 0);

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

    // A dotted line between two boxes {x, y, width, height, side, open}: of some curves, the one
    // that runs through the fewest others, and then the shortest. {x1, y1, cx1, cy1, cx2, cy2, x2, y2}
    function route(boxes, from, to) {
        const span = Math.hypot(to.x + to.width / 2 - from.x - from.width / 2, to.y + to.height / 2 - from.y - from.height / 2);
        // Plain numbers: this loop runs a hundred thousand times on a big map.
        const edges = [];
        for (const box of boxes)
            edges.push(box.x - 5, box.x + box.width + 5, box.y - 5, box.y + box.height + 5);
        const count = edges.length;
        let best = null;
        let least = Infinity;

        for (const a of doors(from)) {
            for (const b of doors(to)) {
                // Each end bends as much as it likes.
                for (let bends = 0; bends < 16; bends++) {
                    const near = Math.max(36, span * [0.3, 0.6, 0.9, 1.2][bends % 4]);
                    const far = Math.max(36, span * [0.3, 0.6, 0.9, 1.2][bends >> 2]);
                    const x1 = a.x, y1 = a.y, x2 = b.x, y2 = b.y;
                    const cx1 = x1 + a.dx * near, cy1 = y1 + a.dy * near, cx2 = x2 + b.dx * far, cy2 = y2 + b.dy * far;
                    // Close enough that no line of text fits between two of them.
                    const steps = Math.ceil((span + near + far) / 23);
                    let cost = 0;
                    let lastX = x1;
                    let lastY = y1;

                    for (let step = 1; step <= steps && cost < least; step++) {
                        const t = step / steps, u = 1 - t;
                        const p = u * u * u, q = 3 * u * u * t, r = 3 * u * t * t, s = t * t * t;
                        const x = p * x1 + q * cx1 + r * cx2 + s * x2;
                        const y = p * y1 + q * cy1 + r * cy2 + s * y2;

                        cost += Math.sqrt((x - lastX) * (x - lastX) + (y - lastY) * (y - lastY));
                        lastX = x;
                        lastY = y;
                        for (let at = 0; at < count; at += 4) {
                            if (y > edges[at + 2] && y < edges[at + 3] && x > edges[at] && x < edges[at + 1]) {
                                cost += 220;
                                break;
                            }
                        }
                    }
                    if (cost < least) {
                        least = cost;
                        best = { x1: x1, y1: y1, cx1: cx1, cy1: cy1, cx2: cx2, cy2: cy2, x2: x2, y2: y2 };
                    }
                }
            }
        }
        return best;
    }

    // Where a line can leave a box: above, below, and on the outside when nothing is open there.
    function doors(box) {
        const middle = box.x + box.width / 2;
        const found = [{ x: middle, y: box.y - 12, dx: 0, dy: -1 }, { x: middle, y: box.y + box.height + 12, dx: 0, dy: 1 }];

        if (box.side !== 0 && !box.open)
            found.push({ x: box.side > 0 ? box.x + box.width + 28 : box.x - 28, y: box.y + box.height / 2, dx: box.side, dy: 0 });
        return found;
    }

    function along(way, t) {
        const u = 1 - t;
        const mix = (a, b, c, d) => u * u * u * a + 3 * u * u * t * b + 3 * u * t * t * c + t * t * t * d;

        return Qt.point(mix(way.x1, way.cx1, way.cx2, way.x2), mix(way.y1, way.cy1, way.cy2, way.y2));
    }

    // The place for the words on a line: near its middle, where they cover the least.
    function rest(boxes, way, width, height) {
        let best = null;
        let least = Infinity;

        for (const t of [0.5, 0.42, 0.58, 0.34, 0.66, 0.26, 0.74]) {
            const at = along(way, t);
            const gap = Qt.rect(at.x - width / 2, at.y - height / 2, width, height);
            const over = boxes.reduce((sum, box) => sum + Math.max(0, Math.min(gap.right, box.x + box.width) - Math.max(gap.left, box.x)) * Math.max(0, Math.min(gap.bottom, box.y + box.height) - Math.max(gap.top, box.y)), 0);

            if (over < least) {
                least = over;
                best = gap;
            }
        }
        return best;
    }

    // The same for a line that fades: `away` from the end you stand on.
    function restNear(way, backwards, away, width, height) {
        let last = along(way, backwards ? 1 : 0);
        let walked = 0;

        for (let step = 1; step <= 200 && walked < away; step++) {
            const at = along(way, backwards ? 1 - step / 200 : step / 200);

            walked += Math.hypot(at.x - last.x, at.y - last.y);
            last = at;
        }
        return Qt.rect(last.x - width / 2, last.y - height / 2, width, height);
    }

    // The dots of a line and the head of its arrow, as an SVG path. None in the `gaps`, where words are.
    function dots(way, gaps) {
        const size = 1.5;
        const head = Math.atan2(way.y2 - way.cy2, way.x2 - way.cx2);
        const corner = (far, turn) => (way.x2 + Math.cos(head + turn) * far).toFixed(1) + " " + (way.y2 + Math.sin(head + turn) * far).toFixed(1);
        let path = "M" + corner(5, 0) + "L" + corner(6, 2.5) + "L" + corner(6, -2.5) + "Z";
        let walked = 0;
        let last = Qt.point(way.x1, way.y1);

        for (let step = 0; step <= 400; step++) {
            const at = along(way, step / 400);

            walked += Math.hypot(at.x - last.x, at.y - last.y);
            last = at;
            if (step > 0 && walked < 8 || Math.hypot(way.x2 - at.x, way.y2 - at.y) < 9)
                continue;
            walked = 0;
            if (!gaps.some(gap => at.x > gap.x && at.x < gap.x + gap.width && at.y > gap.y && at.y < gap.y + gap.height))
                path += "M" + (at.x - size).toFixed(1) + " " + at.y.toFixed(1) + "a1.5 1.5 0 1 0 3 0a1.5 1.5 0 1 0 -3 0Z";
        }
        return path;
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

    // "2.1.3" for every node: its topic, and then its place among its brothers, as in the file.
    // The introduction is 0, and the title has none.
    function addresses(nodes, kin) {
        const found = nodes.map(() => "");
        let topics = 0;

        for (let id = 1; id < nodes.length; id++) {
            const parent = nodes[id].parent;

            if (parent === 0)
                found[id] = nodes[id].intro ? "0" : String(++topics);
            else
                found[id] = found[parent] + "." + (kin[parent].children.indexOf(id) + 1);
        }
        return found;
    }

    // What somebody typed, as an address. A comma is a dot: some number pads have no other.
    function address(typed) {
        return typed.split(/[.,]+/).filter(part => part.length > 0).map(part => String(Number(part))).join(".");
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
