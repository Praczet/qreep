import QtQuick
import QtTest
import "../core"

TestCase {
    name: "DiskLevels"

    DiskLevels {
        id: levels
    }

    function test_free_percent_ignores_roots_reserve() {
        compare(levels.freePercent({ totalBytes: 110, usedBytes: 90, freeBytes: 10 }), 10);
        verify(isNaN(levels.freePercent(null)));
    }

    function test_level_data() {
        return [
            { tag: "plenty", percent: 40, previous: "", level: "" },
            { tag: "low", percent: 4.9, previous: "", level: "warning" },
            { tag: "nearly gone", percent: 1.6, previous: "", level: "critical" },
            { tag: "just over the line is still low", percent: 5.2, previous: "warning", level: "warning" },
            { tag: "just over critical is still critical", percent: 2.3, previous: "critical", level: "critical" },
            { tag: "cleaned up", percent: 6, previous: "critical", level: "" },
            { tag: "unknown keeps the last answer", percent: NaN, previous: "warning", level: "warning" }
        ];
    }

    function test_level(data) {
        compare(levels.level(data.percent, data.previous), data.level);
    }

    function test_tells_once_a_day_and_when_it_gets_worse() {
        const day = levels.repeatAfterMs;

        verify(levels.shouldTell("warning", "", 0, 1000));
        verify(!levels.shouldTell("warning", "warning", 1000, 2000));
        verify(levels.shouldTell("critical", "warning", 1000, 2000));
        verify(!levels.shouldTell("warning", "critical", 1000, 2000));
        verify(levels.shouldTell("warning", "warning", 1000, 1000 + day));
        verify(!levels.shouldTell("", "critical", 0, 5 * day));
    }
}
