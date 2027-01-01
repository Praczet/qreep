import QtQuick

// From cells to pixels: where the boxes, lanes and arrows of a diagram go, when you know how big
// the boxes are. tools/bymysoul chose the cells; this only chooses the way of each arrow.
//
// No Quickshell in here, so qmltestrunner can load it: tests/tst_diagram_layout.qml.
QtObject {
    id: rootQyDiagramLayout

    // Room between columns and rows, and inside a lane.
    property real gapX: 84
    property real gapY: 42
    property real lanePad: 30
    property real laneGap: 26
    // Arrows that leave or arrive together keep this far apart.
    property real lane: 13

    // `size(id)` is {width, height} of a box, `said(edge)` how wide its words are, `laneRoom` the
    // width of the widest lane name. Gives {boxes, lanes, arrows, width, height}.
    function place(diagram, size, said, laneRoom) {
        const nodes = diagram.nodes;
        const edges = diagram.edges;

        if (nodes.length === 0)
            return { boxes: [], lanes: [], arrows: [], width: 0, height: 0 };

        const last = id => nodes[id].col + nodes[id].span - 1;
        const cols = Math.max(...nodes.map((node, id) => last(id))) + 1;
        const rows = Math.max(...nodes.map(node => node.row)) + 1;
        const kinds = edges.map(edge => edge.while && nodes[edge.from].row !== nodes[edge.to].row ? "while" : last(edge.from) < nodes[edge.to].col ? "on" : nodes[edge.from].col <= last(edge.to) && last(edge.from) >= nodes[edge.to].col ? "across" : "back");

        // Columns are as wide as their widest box. A longer element stretches over several.
        const wide = Array(cols).fill(44);
        const gaps = Array(cols + 1).fill(gapX);
        nodes.forEach((node, id) => {
            if (node.span === 1)
                wide[node.col] = Math.max(wide[node.col], size(id).width);
        });
        edges.forEach((edge, at) => {
            if (kinds[at] === "while")
                wide[edge.slot] = Math.max(wide[edge.slot], said(edge) + 34);
            else if (kinds[at] === "on" && said(edge) > 0)
                gaps[last(edge.from) + 1] = Math.max(gaps[last(edge.from) + 1], said(edge) + 62);
        });
        const left = [];
        const start = laneRoom > 0 ? laneRoom + 56 : 0;
        for (let col = 0, x = start; col < cols; col++) {
            left.push(x);
            x += wide[col] + gaps[col + 1];
        }
        nodes.forEach((node, id) => {
            const short = size(id).width - (left[last(id)] + wide[last(id)] - left[node.col]);
            if (node.span > 1 && short > 0) {
                wide[last(id)] += short;
                for (let col = last(id) + 1; col < cols; col++)
                    left[col] += short;
            }
        });
        const right = left[cols - 1] + wide[cols - 1];

        // An arrow back goes over everything, or below it when that is the freer way.
        const standing = (col, from, to) => nodes.filter(node => node.col <= col && col < node.col + node.span && node.row > from && node.row < to).length;
        const over = Array(rows).fill(0);
        const below = Array(rows).fill(0);
        const around = edges.map((edge, at) => {
            if (kinds[at] !== "back")
                return null;
            const a = nodes[edge.from], b = nodes[edge.to];
            const top = Math.min(a.row, b.row), bottom = Math.max(a.row, b.row);
            const high = standing(a.col, top - 1, a.row) + standing(b.col, top - 1, b.row);
            const low = standing(a.col, a.row, bottom + 1) + standing(b.col, b.row, bottom + 1);
            return high <= low ? { up: true, row: top, turn: over[top]++ } : { up: false, row: bottom, turn: below[bottom]++ };
        });

        const lanes = diagram.lanes.map(() => null);
        const middle = [];
        let y = 0;
        for (let row = 0; row < rows; row++) {
            const lane = diagram.lanes.findIndex(one => one.row === row);
            const ends = diagram.lanes.findIndex(one => one.row + one.rows - 1 === row);
            const tall = Math.max(34, ...nodes.map((node, id) => node.row === row ? size(id).height : 0));
            const loops = count => count > 0 ? 30 + count * 15 : 0;

            if (lane >= 0) {
                lanes[lane] = { x: 0, y: y, width: right + lanePad, height: 0 };
                y += lanePad;
            }
            y += loops(over[row]);
            middle.push(y + tall / 2);
            y += tall + loops(below[row]);
            if (ends >= 0) {
                y += lanePad;
                lanes[ends].height = y - lanes[ends].y;
                y += laneGap;
            } else {
                y += gapY;
            }
        }
        const height = y - (diagram.lanes.length > 0 ? laneGap : gapY);

        const boxes = nodes.map((node, id) => {
            const box = size(id);
            const width = node.span > 1 ? left[last(id)] + wide[last(id)] - left[node.col] : box.width;
            const x = node.span > 1 ? left[node.col] : left[node.col] + (wide[node.col] - width) / 2;
            return { x: x, y: middle[node.row] - box.height / 2, width: width, height: box.height };
        });

        const ports = portsOf(nodes, edges, kinds, boxes);
        // The short ones first: they have the least choice.
        const ordered = edges.map((edge, at) => at).sort((a, b) => nodes[edges[a].to].col - last(edges[a].from) - nodes[edges[b].to].col + last(edges[b].from) || a - b);
        const arrows = [];
        const drawn = [];
        for (const at of ordered) {
            const edge = edges[at];
            const a = boxes[edge.from], b = boxes[edge.to];
            // A diamond is not as wide beside its middle.
            const inset = (id, off) => nodes[id].shape === "question" && !nodes[id].bare ? Math.abs(off) * boxes[id].width / boxes[id].height : 0;
            let way;

            if (kinds[at] === "on")
                way = onward(edge, a, b, ports, at, inset, last(edge.from) + 1, nodes[edge.to].col, left, gaps, boxes, drawn);
            else if (kinds[at] === "while")
                way = falling(a, b, left[edge.slot] + wide[edge.slot] / 2, ports.out[at] || 0);
            else if (kinds[at] === "across")
                way = across(edges, edge, a, b, id => inset(id, 0), nodes);
            else
                way = back(a, b, around[at], middle, boxes, nodes);
            arrows[at] = Object.assign({ dots: edge.while }, way);
        }
        return { boxes: boxes, lanes: lanes, arrows: arrows, width: right + (diagram.lanes.length > 0 ? lanePad : 0), height: height };
    }

    // How far from the middle of its box each arrow leaves and arrives, so they do not cross at the door.
    function portsOf(nodes, edges, kinds, boxes) {
        const out = {}, into = {};
        const middle = id => boxes[id].y + boxes[id].height / 2;

        for (let id = 0; id < nodes.length; id++) {
            const leaving = [], coming = [];

            edges.forEach((edge, at) => {
                if (edge.from === id && (kinds[at] === "on" || kinds[at] === "while"))
                    leaving.push(at);
                if (edge.to === id && kinds[at] === "on")
                    coming.push(at);
            });
            // Of two that go the same way, the one that turns first is on that side.
            leaving.sort((a, b) => {
                const wayA = Math.sign(middle(edges[a].to) - middle(id)), wayB = Math.sign(middle(edges[b].to) - middle(id));
                const farA = kinds[a] === "while" ? edges[a].slot : nodes[edges[a].to].col, farB = kinds[b] === "while" ? edges[b].slot : nodes[edges[b].to].col;
                return wayA - wayB || (wayA < 0 ? farA - farB : farB - farA) || a - b;
            });
            coming.sort((a, b) => middle(edges[a].from) - middle(edges[b].from) || a - b);
            const step = count => Math.min(lane, (boxes[id].height - 16) / Math.max(1, count));
            leaving.forEach((at, place) => out[at] = (place - (leaving.length - 1) / 2) * step(leaving.length));
            coming.forEach((at, place) => into[at] = (place - (coming.length - 1) / 2) * step(coming.length));
        }
        return { out: out, into: into };
    }

    // Left to right: straight, or changing height once, in the gap where that crosses the least.
    function onward(edge, a, b, ports, at, inset, first, end, left, gaps, boxes, drawn) {
        const from = Qt.point(a.x + a.width - inset(edge.from, ports.out[at]) - (ports.out[at] !== 0 && inset(edge.from, ports.out[at]) > 0 ? 6 : 0), a.y + a.height / 2 + ports.out[at]);
        const to = Qt.point(b.x + inset(edge.to, ports.into[at]) - 4, b.y + b.height / 2 + ports.into[at]);
        let best = null;

        for (let col = first; col <= end; col++) {
            const way = [from, Qt.point(col === first ? from.x : left[col] - gaps[col], from.y), Qt.point(col === end ? to.x : left[col], to.y), to];
            const line = sample(way);
            let price = 0.1 * (end - col);

            boxes.forEach((box, id) => {
                if (id !== edge.from && id !== edge.to && line.some(spot => spot.x > box.x - 7 && spot.x < box.x + box.width + 7 && spot.y > box.y - 7 && spot.y < box.y + box.height + 7))
                    price += 100;
            });
            for (const other of drawn)
                price += 9 * crossings(line, other);
            if (best === null || price < best.price)
                best = { price: price, way: way, line: line };
        }
        drawn.push(best.line);

        const way = best.way;
        const points = [from];
        for (let step = 1; step < 4; step++) {
            const p = way[step - 1];
            const q = step === 3 || way[step].x === to.x ? Qt.point(Math.min(way[step].x, to.x - 7), way[step].y) : way[step];
            if (Math.abs(q.x - p.x) > 1)
                points.push(Qt.point((p.x + q.x) / 2, p.y), Qt.point((p.x + q.x) / 2, q.y), q);
        }
        const flat = Math.abs(from.y - to.y) < 26;
        const run = way[1].x - from.x;
        // Its words: on the straight part, or beside the bend.
        const say = flat ? { x: from.x + 30, y: from.y + (ports.out[at] > 1 ? 17 : -15), align: 0 } : run > 40 ? { x: from.x + 30, y: from.y - 15, align: 0 } : { x: (way[1].x + way[2].x) / 2 + (to.y > from.y ? 14 : -14), y: (from.y + to.y) / 2, align: to.y > from.y ? 0 : 1 };
        return { points: points, tip: to, angle: 0, say: say };
    }

    // Added while something runs: along its own row, and then down, or up, into the running one.
    function falling(a, b, x, off) {
        const down = b.y > a.y;
        const to = Qt.point(x, down ? b.y - 4 : b.y + b.height + 4);
        const end = Qt.point(x, to.y + (down ? -7 : 7));
        const from = Qt.point(a.x + a.width, a.y + a.height / 2 + off);
        const way = down ? 1 : -1;
        let points;

        if (from.x > x - 12) {
            const begin = Qt.point(x, down ? a.y + a.height : a.y);
            points = [begin, begin, end, end];
        } else {
            const turn = Math.min(58, x - from.x, Math.abs(end.y - from.y));
            const corner = Qt.point(x - turn, from.y), after = Qt.point(x, from.y + way * turn);
            points = [from, from, corner, corner, Qt.point(x - turn * 0.35, from.y), Qt.point(x, from.y + way * turn * 0.35), after, after, end, end];
        }
        return { points: points, tip: to, angle: 90 * way, say: { x: x + 13, y: to.y - way * 24, align: 0 } };
    }

    // In the same column: straight up or down. Two that answer each other stand side by side.
    function across(edges, edge, a, b, inset, nodes) {
        const way = b.y > a.y ? 1 : -1;
        const answered = edges.some(other => other.from === edge.to && other.to === edge.from);
        const off = answered ? 15 * way : 0;
        const x = Math.max(a.x, b.x) / 2 + Math.min(a.x + a.width, b.x + b.width) / 2 + off;
        const cut = (id, box) => nodes[id].shape === "question" && !nodes[id].bare ? Math.abs(x - box.x - box.width / 2) * box.height / box.width : 0;
        const from = Qt.point(x, (way > 0 ? a.y + a.height : a.y) - way * cut(edge.from, a));
        const to = Qt.point(x, (way > 0 ? b.y : b.y + b.height) + way * (cut(edge.to, b) - 4));
        const end = Qt.point(x, to.y - way * 7);

        return { points: [from, from, end, end], tip: to, angle: 90 * way, say: { x: x + (off < 0 ? -12 : 12), y: (from.y + to.y) / 2, align: off < 0 ? 1 : 0 } };
    }

    // Right to left: up, over the row, and down again. Or the same way below it.
    function back(a, b, round, middle, boxes, nodes) {
        const way = round.up ? -1 : 1;
        const row = boxes.filter((box, id) => nodes[id].row === round.row);
        const edge = round.up ? Math.min(...row.map(box => box.y)) : Math.max(...row.map(box => box.y + box.height));
        const y = edge + way * (28 + round.turn * 15);
        const from = Qt.point(a.x + a.width / 2 - 8 * round.turn, round.up ? a.y : a.y + a.height);
        const to = Qt.point(b.x + b.width / 2 + 8 * round.turn, round.up ? b.y - 4 : b.y + b.height + 4);
        const turnA = Math.min(40, Math.abs(from.y - y)), turnB = Math.min(40, Math.abs(to.y - y));
        const reach = Math.min(60, Math.abs(from.x - to.x) / 2);
        const upA = Qt.point(from.x, y - way * turnA), flatA = Qt.point(from.x - reach, y), flatB = Qt.point(to.x + reach, y), upB = Qt.point(to.x, y - way * turnB);
        const end = Qt.point(to.x, to.y + way * 7);

        return {
            points: [from, from, upA, upA, Qt.point(from.x, y), Qt.point(from.x, y), flatA, flatA, flatB, flatB, Qt.point(to.x, y), Qt.point(to.x, y), upB, upB, end, end],
            tip: to, angle: -90 * way, say: { x: (from.x + to.x) / 2, y: y + way * 13, align: 2 }
        };
    }

    // The way of an arrow as a line of points; for the curves, `points` is enough.
    function sample(way) {
        const line = [];

        for (let step = 1; step < way.length; step++) {
            const p = way[step - 1], q = way[step];
            for (let at = 0; at <= 10; at++) {
                const t = at / 10;
                line.push(Qt.point(p.x + (q.x - p.x) * t, p.y + (q.y - p.y) * t * t * (3 - 2 * t)));
            }
        }
        return line;
    }

    function crossings(one, other) {
        const side = (p, q, r) => (q.x - p.x) * (r.y - p.y) - (q.y - p.y) * (r.x - p.x);
        let found = 0;

        for (let i = 1; i < one.length; i++) {
            for (let j = 1; j < other.length; j++) {
                if (side(one[i - 1], one[i], other[j - 1]) * side(one[i - 1], one[i], other[j]) < 0 && side(other[j - 1], other[j], one[i - 1]) * side(other[j - 1], other[j], one[i]) < 0)
                    found++;
            }
        }
        return found;
    }

    // Cubic curves as points close together, for a band or a row of dots.
    function along(points) {
        const line = points.length > 0 ? [points[0]] : [];

        for (let at = 0; at + 3 < points.length; at += 3) {
            const [p, c, d, q] = points.slice(at, at + 4);
            if (Math.abs(q.x - p.x) + Math.abs(q.y - p.y) < 0.5)
                continue;
            // A straight piece needs no corners in between, only enough to thin out.
            const steps = p === c && d === q ? 6 : 22;
            for (let step = 1; step <= steps; step++) {
                const t = step / steps, u = 1 - t;
                line.push(Qt.point(u * u * u * p.x + 3 * u * u * t * c.x + 3 * u * t * t * d.x + t * t * t * q.x, u * u * u * p.y + 3 * u * u * t * c.y + 3 * u * t * t * d.y + t * t * t * q.y));
            }
        }
        return line;
    }

    // Who is next in a direction: what an arrow leads to first, then whatever is near.
    function neighbour(plan, edges, id, x, y) {
        const middle = box => Qt.point(box.x + box.width / 2, box.y + box.height / 2);
        const here = middle(plan.boxes[id]);
        let best = id, least = Infinity;

        plan.boxes.forEach((box, other) => {
            const there = middle(box);
            const ahead = (there.x - here.x) * x + (there.y - here.y) * y;
            const aside = Math.abs((there.x - here.x) * y) + Math.abs((there.y - here.y) * x);
            const joined = edges.some(edge => edge.from === id && edge.to === other || edge.to === id && edge.from === other);

            // A long box is beside you as soon as its edge is.
            if (other === id || ahead < 8 || x !== 0 && (x > 0 ? box.x < here.x : box.x + box.width > here.x) && Math.abs(there.y - here.y) > 1)
                return;
            const price = (ahead + aside * 2) * (joined ? 0.45 : 1);
            if (price < least) {
                best = other;
                least = price;
            }
        });
        return best;
    }
}
