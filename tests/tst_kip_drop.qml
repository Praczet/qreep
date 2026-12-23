import QtQuick
import QtTest
import "../modules/kip/KipDrop.js" as Drop

TestCase {
    name: "KipDrop"

    function test_hanging_is_symmetric_and_reaches_the_drop() {
        const points = Drop.hanging(500, { depth: 60, reach: 200, neck: 4, dropY: 150, radius: 30 });
        const last = points.length - 1;

        compare(points[0].y, 0);
        fuzzyCompare(points[0].x + points[last].x, 1000, 0.001);
        fuzzyCompare(Math.max(...points.map(point => point.y)), 180, 0.001);
    }

    function test_nothing_hangs_from_a_flat_edge() {
        compare(Drop.hanging(500, { depth: 0, reach: 200, neck: 0, dropY: -40, radius: 30 }).length, 0);
    }

    function test_card_has_its_tip_in_the_middle() {
        const points = Drop.card(800, 400, 32, 24, 110);
        const top = points.reduce((best, point) => point.y < best.y ? point : best);

        compare(top.x, 400);
        compare(top.y, -24);
        verify(points.every(point => isFinite(point.x) && point.x >= -0.001 && point.x <= 800.001 && point.y <= 400.001));
    }

    function test_drop_is_round_below_and_pointed_above() {
        compare(Drop.teardrop(0, 34), 34);
        compare(Drop.teardrop(34, 34), 0);
        verify(Drop.teardrop(-34, 34) > 20);
        verify(Drop.teardrop(-80, 34) < 5);
        compare(Drop.teardrop(-34 * Drop.TAPER, 34), 0);
    }

    function test_card_can_be_a_circle() {
        for (const point of Drop.card(68, 68, 34, 0, 110))
            fuzzyCompare(Math.hypot(point.x - 34, point.y - 34), 34, 0.01);
    }

    function test_recoil_goes_from_the_snap_to_flat() {
        compare(Drop.recoil(90, 0), 90);
        fuzzyCompare(Drop.recoil(90, 1), 0, 0.1);
    }
}
