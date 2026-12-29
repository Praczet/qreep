import QtQuick
import QtTest
import "../modules/bymyheart"

TestCase {
    name: "ByMyHeartDrum"

    ByMyHeartDrum {
        id: drum

        half: 300
        flat: 100
        roundest: 150
    }

    function test_the_front_is_flat() {
        compare(drum.roll(0).y, 0);
        compare(drum.roll(-100).y, -100);
        compare(drum.roll(100).squash, 1);
    }

    function test_the_rest_rolls_away_and_never_leaves_the_view() {
        let before = drum.roll(100);

        for (let distance = 120; distance < 900; distance += 20) {
            const spot = drum.roll(distance);
            verify(spot.y >= before.y && spot.y <= 250.001, distance);
            verify(spot.squash <= before.squash && spot.squash >= 0, distance);
            compare(drum.roll(-distance).y, -spot.y);
            before = spot;
        }
        fuzzyCompare(before.squash, 0, 0.0001);
    }

    function test_a_tall_passage_squeezes_the_round_part() {
        drum.flat = 260;
        compare(drum.radius, 40);
        fuzzyCompare(drum.roll(2000).y, 300, 0.001);
        drum.flat = 100;
    }

    function test_turning_brings_the_next_passage_to_the_middle() {
        const heights = [100, 300, 200];

        compare(drum.middle(0, 0, heights, 10), 0);
        compare(drum.middle(1, 0, heights, 10), 210);
        compare(drum.middle(1, 0.5, heights, 10), 105);
        compare(drum.middle(1, 1, heights, 10), 0);
        compare(drum.middle(0, 1, heights, 10), -210);
        compare(drum.middle(2, 1, heights, 10), 260);
        compare(drum.middle(2, 2, heights, 10), 0);
        compare(drum.middle(0, 2, heights, 10), -470);
        compare(drum.middle(0, 0, [100], 10), 0);
    }
}
