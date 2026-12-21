import QtQuick
import QtTest
import "../modules/expose"

TestCase {
    name: "ExposeMap"

    ExposeMap {
        id: map
    }

    readonly property var screen: ({ x: 100, y: 0, width: 1000, height: 500 })

    function client(x, y, width, height, tabs, tab) {
        return { at: [x, y], size: [width, height], tabs: tabs || 0, tab: tab || 0 };
    }

    function test_pack_stays_inside_and_apart() {
        for (let count = 1; count <= 12; count++) {
            const spots = map.pack(Array(count).fill(3.55), 4900, 1220, 44, 44, 900);

            compare(spots.length, count);
            for (let index = 0; index < count; index++) {
                const spot = spots[index];

                verify(spot.height > 100, count + " workspaces are too small");
                verify(spot.x >= -0.01 && spot.x + spot.width <= 4900.01);
                verify(spot.y >= 43.9 && spot.y + spot.height <= 1220.01);
                for (const other of spots.slice(index + 1))
                    verify(spot.x + spot.width <= other.x || spot.y + spot.height <= other.y);
            }
        }
        compare(map.pack([], 100, 100, 1, 1, 100).length, 0);
    }

    function test_four_wide_screens_make_two_rows() {
        const spots = map.pack([3.55, 3.55, 3.55, 3.55], 4900, 1220, 44, 44, 900);

        compare(spots[0].y, spots[1].y);
        verify(spots[2].y > spots[0].y);
    }

    function test_place() {
        const normal = map.place(client(200, 50, 400, 200), screen, 0.5);

        compare([normal.x, normal.y, normal.width, normal.height, normal.outside], [50, 25, 200, 100, false]);

        const lost = map.place(client(5000, 50, 400, 200), screen, 1);

        compare([lost.x, lost.outside], [600, true]);
        // Half over the edge is untidy, not lost.
        verify(!map.place(client(900, 50, 400, 200), screen, 1).outside);

        const tab = map.place(client(100, 0, 900, 200, 3, 2), screen, 1);

        compare([tab.x, tab.width], [600, 300]);
    }

    function test_nearest() {
        const rects = [{ x: 0, y: 0 }, { x: 100, y: 0 }, { x: 0, y: 100 }, { x: 110, y: 100 }].map(rect => ({ x: rect.x, y: rect.y, width: 80, height: 80 }));

        compare(map.nearest(rects, 0, "right"), 1);
        compare(map.nearest(rects, 0, "down"), 2);
        compare(map.nearest(rects, 3, "left"), 2);
        compare(map.nearest(rects, 3, "up"), 1);
        compare(map.nearest(rects, 0, "left"), 0);
        compare(map.nearest(rects, -1, "left"), 0);
        compare(map.nearest([], -1, "left"), -1);
    }
}
