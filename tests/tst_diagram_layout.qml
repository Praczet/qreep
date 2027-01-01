import QtQuick
import QtTest
import "../components"

TestCase {
    id: rootTest

    name: "QyDiagramLayout"

    QyDiagramLayout {
        id: layout
    }

    // [[col, row, span, lane, shape]], [[from, to, say, slot]]. Every box is 120 by 50.
    function diagram(cells, arrows, lanes) {
        return {
            nodes: cells.map(cell => ({ col: cell[0], row: cell[1], span: cell[2] || 1, lane: cell[3] === undefined ? -1 : cell[3], shape: cell[4] || "step", bare: false })),
            edges: arrows.map(arrow => ({ from: arrow[0], to: arrow[1], say: arrow[2] || "", while: arrow[3] !== undefined, slot: arrow[3] })),
            lanes: lanes || []
        };
    }

    function draw(found) {
        return layout.place(found, () => ({ width: 120, height: 50 }), edge => edge.say.length * 8, found.lanes.length > 0 ? 70 : 0);
    }

    function inside(spot, box, room) {
        return spot.x > box.x - room && spot.x < box.x + box.width + room && spot.y > box.y - room && spot.y < box.y + box.height + room;
    }

    function test_boxes_stand_in_rows_and_columns() {
        const plan = draw(diagram([[0, 0], [1, 0], [1, 1]], [[0, 1], [0, 2]]));

        compare(plan.boxes[0].y, plan.boxes[1].y);
        compare(plan.boxes[1].x, plan.boxes[2].x);
        verify(plan.boxes[2].y >= plan.boxes[1].y + 50 + 20);
        compare(plan.width, plan.boxes[1].x + 120);
    }

    function test_an_arrow_touches_its_two_boxes() {
        const plan = draw(diagram([[0, 0], [1, 1], [2, 0]], [[0, 1], [1, 2], [0, 2]]));

        plan.arrows.forEach((arrow, at) => {
            const edge = [[0, 1], [1, 2], [0, 2]][at];
            const a = plan.boxes[edge[0]], b = plan.boxes[edge[1]];
            compare(arrow.points[0].x, a.x + 120);
            verify(Math.abs(arrow.tip.x - b.x) < 5);
            verify(arrow.tip.y > b.y && arrow.tip.y < b.y + 50);
            compare(arrow.points.length % 3, 1);
        });
    }

    function test_a_long_arrow_goes_round_the_boxes() {
        // From the first to the last, past one below and one above.
        const found = diagram([[0, 0], [1, 1], [2, 0], [3, 1]], [[0, 3], [0, 1], [1, 2], [2, 3]]);
        const plan = draw(found);

        plan.arrows.forEach((arrow, at) => {
            plan.boxes.forEach((box, id) => {
                if (id !== found.edges[at].from && id !== found.edges[at].to && at !== 0)
                    verify(!layout.along(arrow.points).some(spot => inside(spot, box, 2)), "arrow " + at + " through " + id);
            });
        });
    }

    function test_words_get_the_room_they_need() {
        const short = draw(diagram([[0, 0], [1, 0]], [[0, 1, "no"]]));
        const long = draw(diagram([[0, 0], [1, 0]], [[0, 1, "only when it is Friday"]]));

        verify(long.boxes[1].x - long.boxes[0].x - 120 > 22 * 8);
        verify(short.boxes[1].x < long.boxes[1].x);
    }

    function test_what_falls_in_arrives_from_above_inside_the_longer_box() {
        const plan = draw(diagram([[0, 0], [0, 1, 3]], [[0, 1, "salt", 2]]));
        const arrow = plan.arrows[0], stew = plan.boxes[1];

        verify(arrow.dots);
        compare(arrow.angle, 90);
        verify(arrow.tip.x > stew.x && arrow.tip.x < stew.x + stew.width);
        verify(arrow.tip.y <= stew.y && arrow.tip.y > stew.y - 6);
    }

    function test_an_arrow_back_goes_over_the_row() {
        const plan = draw(diagram([[0, 0], [1, 0], [2, 0]], [[0, 1], [1, 2], [2, 0]]));
        const top = Math.min(...plan.arrows[2].points.map(spot => spot.y));

        compare(plan.arrows[2].angle, 90);
        verify(top < plan.boxes[1].y - 20);
        verify(top >= 0);
    }

    function test_two_that_answer_each_other_stand_apart() {
        const plan = draw(diagram([[0, 0, 1, -1, "question"], [0, 1]], [[0, 1, "no"], [1, 0]]));

        verify(Math.abs(plan.arrows[0].tip.x - plan.arrows[1].tip.x) > 20);
        compare(plan.arrows.map(arrow => arrow.angle), [90, -90]);
        // The diamond is narrower there, and the arrow still touches it.
        verify(plan.arrows[0].points[0].y < plan.boxes[0].y + 50);
    }

    function test_a_lane_holds_its_boxes_and_its_name() {
        const plan = draw(diagram([[0, 0, 1, 0], [1, 1, 1, 1], [0, 2, 1, 1]], [[0, 1]], [{ row: 0, rows: 1 }, { row: 1, rows: 2 }]));

        [[0, 0], [1, 1], [2, 1]].forEach(([id, lane]) => {
            const box = plan.boxes[id], shelf = plan.lanes[lane];
            verify(box.y > shelf.y && box.y + 50 < shelf.y + shelf.height);
            verify(box.x > 70 && box.x + 120 < shelf.width);
        });
        verify(plan.lanes[1].y > plan.lanes[0].y + plan.lanes[0].height);
        compare(plan.height, plan.lanes[1].y + plan.lanes[1].height);
    }

    function test_walking_follows_the_arrows() {
        const found = diagram([[0, 0], [1, 0], [1, 1], [2, 1]], [[0, 2], [2, 3], [1, 3]]);
        const plan = draw(found);

        compare(layout.neighbour(plan, found.edges, 0, 1, 0), 2);
        compare(layout.neighbour(plan, found.edges, 2, 0, -1), 1);
        compare(layout.neighbour(plan, found.edges, 3, -1, 0), 2);
        compare(layout.neighbour(plan, found.edges, 3, 1, 0), 3);
    }

    function test_nothing_is_not_a_problem() {
        compare(draw(diagram([], [])).boxes, []);
    }
}
