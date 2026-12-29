import QtQuick
import QtTest
import "../modules/city"

TestCase {
    name: "CityNumbers"

    CityNumbers {
        id: numbers
    }

    function onTheWall() {
        return Object.keys(numbers.bound).map(Number);
    }

    function test_the_same_seed_is_the_same_wall() {
        numbers.start(84);
        const digits = numbers.digits.join("");
        const groups = numbers.groups.join();

        numbers.start(85);
        verify(numbers.digits.join("") !== digits);
        numbers.start(84);
        compare(numbers.digits.join(""), digits);
        compare(numbers.groups.join(), groups);
    }

    function test_groups_are_whole_and_apart() {
        for (let seed = 1; seed <= 40; seed++) {
            numbers.start(seed * 7919);
            compare(onTheWall().length, 3);
            for (const group of onTheWall()) {
                const cells = numbers.cellsOf(group);

                verify(cells.length >= 4 && cells.length <= 8, "seed " + seed);
                // Every one can be reached from the first.
                const seen = [cells[0]];
                for (let i = 0; i < seen.length; i++)
                    numbers.beside(seen[i]).forEach(cell => { if (numbers.groups[cell] === group && seen.indexOf(cell) < 0) seen.push(cell); });
                compare(seen.length, cells.length);
                verify(cells.every(cell => numbers.around(cell).every(other => numbers.groups[other] < 0 || numbers.groups[other] === group)));
            }
        }
    }

    function test_a_file_can_always_be_finished() {
        for (let seed = 1; seed <= 25; seed++) {
            numbers.start(seed * 104729);
            for (let i = 0; i < numbers.total; i++) {
                verify(!numbers.done);
                verify(onTheWall().length > 0, "seed " + seed + " step " + i);
                numbers.take(onTheWall()[0]);
            }
            verify(numbers.done);
            compare(numbers.sorted, [3, 3, 3, 3]);
            compare(onTheWall().length, 0);
            compare(numbers.nearest(0), -1);
        }
    }

    function test_nobody_is_taken_twice() {
        numbers.start(5);
        const group = onTheWall()[0];

        numbers.take(group);
        numbers.take(group);
        numbers.take(-1);
        compare(numbers.found, 1);
    }

    function test_every_home_has_a_loyalty() {
        const first = numbers.loyalty(84, 162, -1);

        compare(first.length, 162);
        compare(numbers.tally(first).reduce((sum, count) => sum + count, 0), 162);
        // The same dice, the same people; other dice, others.
        compare(numbers.loyalty(84, 162, -1), first);
        verify(numbers.loyalty(85, 162, -1).join() !== first.join());
        compare(numbers.tally(numbers.loyalty(84, 0, 0)), [0, 0, 0, 0, 0]);
    }

    function test_the_file_for_the_light() {
        const homes = ["b04-1-1", "b04-1-2", "b04-2-1", "b04-3-1"];
        const all = numbers.colors;
        const text = numbers.light({ name: "b04", edges: true }, homes, [0, 2, 2, 4]);

        compare(JSON.parse(text), { building: "b04", "for": "5m", edges: all[2], windows: { [all[0]]: ["1-1"], [all[2]]: ["1-2", "2-1"], [all[4]]: ["3-1"] } });
        verify(text.indexOf('[ "1-2", "2-1" ]') > 0, text);
        compare(JSON.parse(numbers.light({ name: "b04" }, homes, [4, 4, 1, 1])).edges, all[1]);
        compare(JSON.parse(numbers.light({ name: "b01", edges: false }, homes, [1, 1, 1, 1])).edges, undefined);
    }

    function test_which_buildings() {
        verify(numbers.clear({ name: "b04", shown: 32, window_px: 20 }));
        verify(!numbers.clear({ name: "b50", shown: 235, window_px: 2 }) && numbers.visible({ shown: 235, window_px: 2 }));
        verify(!numbers.visible({ name: "b20", shown: 0, window_px: 0 }));
        verify(numbers.clear({ name: "b20" }));
    }

    function test_the_whole_city_is_mostly_obedient() {
        const all = [0, 0, 0, 0, 0];

        for (let house = 1; house <= 65; house++) {
            const dice = house * 15485863;

            numbers.tally(numbers.loyalty(dice, 80, -1)).forEach((count, level) => all[level] += count);
            compare(numbers.loyalty(dice, 5, 3)[3], 4);
        }
        console.log("of 5200:", all.join(" "));
        verify(all.every(count => count > 100));
        verify(all[4] < all[0]);
        verify(all[3] + all[4] < 5200 * 0.4);
    }

    function test_the_edges() {
        compare(numbers.around(0).length, 3);
        compare(numbers.beside(0).length, 2);
        compare(numbers.around(numbers.columns + 1).length, 8);
    }
}
