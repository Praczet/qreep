import QtQuick
import QtTest
import "../modules/bymymind"

TestCase {
    name: "ByMyMindLayout"

    ByMyMindLayout {
        id: layout
    }

    // parents[i] is the parent of node i; hints by node.
    function tree(parents, hints) {
        return parents.map((parent, id) => ({ parent: parent, key: "n" + id, hints: (hints || {})[id] || [] }));
    }

    function sides(nodes) {
        return layout.family(nodes).map(one => one.side);
    }

    function test_the_first_half_goes_right_and_children_follow() {
        compare(sides(tree([-1, 0, 1, 0, 0, 4])), [0, 1, 1, 1, -1, -1]);
    }

    function test_a_hint_moves_a_topic_and_the_rest_balances() {
        compare(sides(tree([-1, 0, 0, 0, 0], { 1: ["left"] })), [0, -1, 1, 1, -1]);
        compare(sides(tree([-1, 0, 0, 0, 0], { 4: ["right"] })), [0, 1, -1, -1, 1]);
    }

    function test_a_colour_flows_down_until_another_one() {
        // 1 is teal and has 2; 3 below it is red and has 4. 5 has no colour.
        const nodes = tree([-1, 0, 1, 1, 3, 0], { 1: ["left", "teal"], 3: ["star", "red"] });
        const names = nodes.map((node, id) => layout.colourOf(nodes, id, ["red", "teal"]));

        compare(names, ["", "teal", "teal", "red", "red", ""]);
        // For a moment the map can be shorter than what is drawn.
        compare(layout.colourOf([], 3, ["red"]), "");
    }

    function test_a_text_makes_only_its_own_branch_longer() {
        const nodes = tree([-1, 0, 0, 0, 0, 1]);
        const kin = layout.family(nodes);
        const seen = nodes.map(() => true);
        const plain = layout.place(kin, seen, () => ({ width: 100, height: 20 }));
        const said = layout.place(kin, seen, id => ({ width: 100, height: 20, sayWidth: id === 1 || id === 4 ? 80 : 0, sayHeight: id === 1 ? 50 : 0 }));

        // Right and left, and what hangs on it goes along.
        compare(said[1].x, plain[1].x + 80);
        compare(said[5].x, plain[5].x + 80);
        compare(said[4].x, plain[4].x - 80);
        compare(said[2].x, plain[2].x);
        // A number only when the branch is too short for it.
        compare(layout.place(kin, seen, () => ({ width: 100, height: 20, numberWidth: 90 }))[5].x - plain[5].x, 90 - layout.reach[2]);
        // The words stand above the branch, so they need that height on both sides of it.
        compare(said[2].y - said[1].y, 50 + 10 + layout.gaps[1]);
    }

    function test_a_dotted_line_goes_around_what_is_between() {
        const box = (x, y, more) => Object.assign({ x: x, y: y, width: 100, height: 20, side: 1, open: false }, more);
        const boxes = [0, 40, 80, 120].map(y => box(0, y));
        const through = way => Array.from({ length: 101 }, (_, t) => layout.along(way, t / 100)).some(at => boxes.some(one => at.x > one.x && at.x < one.x + one.width && at.y > one.y && at.y < one.y + one.height));
        const way = layout.route(boxes, boxes[0], boxes[3]);

        verify(!through(way));
        verify(way.x1 > 100 && way.x2 > 100);
        // Nor does a long one slip through a thin line of text.
        const wall = Array.from({ length: 12 }, (_, at) => box(600 + at * 40, -300 + at * 50, { width: 30, height: 14 }));
        const long = layout.route(wall, box(0, 0), box(1500, 0, { side: -1 }));
        verify(!Array.from({ length: 2001 }, (_, t) => layout.along(long, t / 2000)).some(at => wall.some(one => at.x > one.x && at.x < one.x + one.width && at.y > one.y && at.y < one.y + one.height)));
        // What is open on the outside cannot be left there.
        compare(layout.route(boxes, box(0, 0, { open: true }), boxes[3]).x1, 50);
        // On the left the outside is the left.
        verify(layout.route([], box(0, 0, { side: -1, open: false }), box(0, 400, { side: -1 })).cy1 !== 0);
        compare(layout.doors(box(0, 0, { side: -1 }))[2].x, -28);

        const count = gaps => layout.dots(way, gaps).split("a1.5 1.5 0 1 0 3").length;
        const gap = layout.rest(boxes, way, 60, 20);
        verify(boxes.every(one => gap.x >= one.x + one.width || gap.y >= one.y + one.height || gap.y + gap.height <= one.y));
        verify(count([gap]) < count([]));

        const straight = { x1: 0, y1: 0, cx1: 100, cy1: 0, cx2: 200, cy2: 0, x2: 300, y2: 0 };
        fuzzyCompare(layout.restNear(straight, false, 100, 40, 20).x, 80, 3);
        fuzzyCompare(layout.restNear(straight, true, 100, 40, 20).x, 180, 3);
    }

    function test_the_contents_are_only_headings() {
        const nodes = tree([-1, 0, 1, 1, 3, 0, 5]);
        const family = layout.family(nodes);

        // Without headings: the topics, and what carries something.
        compare(layout.outline(nodes, family).seen, [true, true, false, true, false, true, false]);
        // A heading in a list keeps the line it hangs on.
        [1, 4].forEach(id => nodes[id].kind = "heading");
        const only = layout.outline(nodes, family);
        compare(only.seen, [true, true, false, true, true, false, false]);
        compare(only.kin.map(one => one.children), [[1], [3], [], [4], [], [], []]);
        compare(only.kin[4].side, family[4].side);
        compare(family[1].children, [2, 3]);
    }

    function test_every_node_has_an_address() {
        const nodes = tree([-1, 0, 1, 0, 3, 4, 4, 3, 0]);

        nodes[1].intro = true;
        compare(layout.addresses(nodes, layout.family(nodes)), ["", "0", "0.1", "1", "1.1", "1.1.1", "1.1.2", "1.2", "2"]);
        compare(["1.1.2", "1,1,2", "1.1.", "01", ".", ""].map(layout.address), ["1.1.2", "1.1.2", "1.1", "1", "", ""]);
    }

    function test_a_folded_branch_hides_everything_below() {
        const nodes = tree([-1, 0, 1, 2]);

        compare(layout.seen(nodes, {}), [true, true, false, false]);
        compare(layout.seen(nodes, { n2: true }), [true, true, false, false]);
        compare(layout.seen(nodes, { n1: true, n2: true }), [true, true, true, true]);
    }

    function test_boxes_never_overlap_and_sides_mirror() {
        const nodes = tree([-1, 0, 1, 1, 1, 0, 0, 6, 6, 0]);
        const kin = layout.family(nodes);
        const seen = nodes.map(() => true);
        const size = id => ({ width: 100 + id * 7, height: 20 + (id * 13) % 50 });
        const spots = layout.place(kin, seen, size);

        for (let a = 0; a < nodes.length; a++) {
            for (let b = a + 1; b < nodes.length; b++) {
                const apartX = spots[a].x + size(a).width <= spots[b].x || spots[b].x + size(b).width <= spots[a].x;
                const apartY = spots[a].y + size(a).height <= spots[b].y || spots[b].y + size(b).height <= spots[a].y;
                verify(apartX || apartY, a + " on " + b);
            }
            if (a > 0)
                compare(Math.sign(spots[a].x + size(a).width / 2), kin[a].side);
        }
    }

    function test_a_folded_node_waits_at_the_edge_of_its_parent() {
        const nodes = tree([-1, 0, 1, 2]);
        const spots = layout.place(layout.family(nodes), [true, true, false, false], () => ({ width: 100, height: 20 }));

        compare(spots[2], Qt.point(spots[1].x + 100, spots[1].y + 10));
        compare(spots[3], spots[2]);
    }

    function test_walking_up_and_down_crosses_to_a_cousin() {
        const nodes = tree([-1, 0, 1, 0, 3, 0]);
        const kin = layout.family(nodes);
        const seen = nodes.map(() => true);

        compare(layout.neighbour(kin, seen, 2, 1), 4);
        compare(layout.neighbour(kin, seen, 4, -1), 2);
        compare(layout.neighbour(kin, seen, 4, 1), 4);
        // Past the last topic: straight across, and back.
        compare(layout.neighbour(kin, seen, 3, 1), 5);
        compare(layout.neighbour(kin, seen, 5, 1), 3);
        compare(layout.neighbour(kin, seen, 1, -1), 5);
        compare(layout.neighbour(kin, seen, 0, 1), 0);
    }

    function test_topics_go_round_like_a_clock() {
        // 1 2 | 3 4, and 3 has two children.
        const nodes = tree([-1, 0, 0, 0, 3, 3, 0]);
        const kin = layout.family(nodes);
        const seen = nodes.map(() => true);
        const spots = layout.place(kin, seen, () => ({ width: 100, height: 20 }));

        compare(kin.map(one => one.side), [0, 1, 1, -1, -1, -1, -1]);
        verify(spots[1].y < spots[2].y);
        verify(spots[3].y > spots[6].y);
        // Below a topic it is a text again, and that goes down.
        verify(spots[4].y < spots[5].y);
        compare(layout.neighbour(kin, seen, 2, 1), 3);
        compare(layout.neighbour(kin, seen, 3, -1), 6);
        compare(layout.neighbour(kin, seen, 6, -1), 1);
    }

    function test_the_next_topic_follows_the_file() {
        const kin = layout.family(tree([-1, 0, 1, 0, 0]));

        compare([0, 1, 2, 3, 4].map(id => layout.nextTopic(kin, id, 1)), [1, 3, 3, 4, 1]);
        compare([0, 1, 2, 3, 4].map(id => layout.nextTopic(kin, id, -1)), [4, 4, 4, 1, 3]);
        compare(layout.nextTopic(layout.family(tree([-1])), 0, 1), 0);
    }

    function test_the_thread_is_what_is_above_and_below() {
        const nodes = tree([-1, 0, 1, 1, 3]);

        verify(layout.related(nodes, 0, 3));
        verify(layout.related(nodes, 4, 3));
        verify(!layout.related(nodes, 2, 3));
        verify(layout.under(nodes, 4, 1));
        verify(!layout.under(nodes, 1, 4));
        verify(!layout.under(nodes, 2, 3));
    }

    function test_a_branch_in_the_corner_still_touches_the_frame() {
        compare(layout.curvedIn(50, 100, 30), 0);
        compare(layout.curvedIn(30, 100, 30), 0);
        compare(layout.curvedIn(0, 100, 30), 30);
        compare(layout.curvedIn(-5, 100, 30), 30);
        // Halfway along the quadratic corner, at the top and at the bottom.
        compare(layout.curvedIn(7.5, 100, 30), 7.5);
        compare(layout.curvedIn(92.5, 100, 30), 7.5);
    }

    function test_an_empty_map_is_not_a_problem() {
        compare(layout.place(layout.family([]), [], null), []);
    }
}
