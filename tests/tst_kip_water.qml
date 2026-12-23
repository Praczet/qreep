import QtQuick
import QtTest
import "../modules/kip/KipWater.js" as Water

TestCase {
    name: "KipWater"

    function test_ripple_starts_and_ends_flat() {
        const drop = { x: 100, born: 5, strength: 9 };

        compare(Water.ripple(100, 5, drop), 0);
        compare(Water.ripple(100, 5 + Water.LIFETIME, drop), 0);
        // The ring has run 21 px by then.
        verify(Water.ripple(121, 5.1, drop) > 1);
    }

    function test_rippling_ends_with_the_newest_drop() {
        const drops = [{ x: 0, born: 0, strength: 1 }, { x: 0, born: 2, strength: 1 }];

        verify(!Water.rippling([], 1));
        verify(Water.rippling(drops, 2 + Water.LIFETIME - 0.1));
        verify(!Water.rippling(drops, 2 + Water.LIFETIME));
    }

    function test_ripple_runs_both_ways() {
        const drop = { x: 100, born: 0, strength: 9 };

        fuzzyCompare(Water.ripple(40, 0.4, drop), Water.ripple(160, 0.4, drop), 1e-9);
    }

    function test_lean_never_capsizes() {
        const drops = [{ x: 60, born: 0, strength: 900 }];

        for (let t = 0; t < 2; t += 0.1)
            verify(Math.abs(Water.lean(100, t, 5, 0, drops)) <= 24);
    }

    function test_add_forgets_old_and_extra_drops() {
        let drops = [];

        for (let i = 0; i < 20; i++)
            drops = Water.add(drops, { x: i, born: i * 0.01, strength: 1 }, 10);
        compare(drops.length, 10);
        compare(drops[9].x, 19);
        compare(Water.add(drops, { x: 0, born: 50, strength: 1 }, 10).length, 1);
    }
}
