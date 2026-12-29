import QtQuick

// The numbers of one file: a wall of digits, and in it a few groups that are afraid. A group
// that is found goes to its bin, and new digits take its place. No Quickshell, and the same
// numbers for the same seed: tests/tst_city_numbers.qml.
QtObject {
    id: rootCityNumbers

    // From the fanatics to the rebels: in the report and on the building.
    readonly property var colors: ["#ffc84a", "#ffe9c8", "#9fd8a0", "#6aa8ff", "#ff4040"]

    property int columns: 32
    property int rows: 13
    property int bins: 4
    // So many groups make a file, and so many are on the wall at once.
    property int total: 12
    property int together: 3

    property int seed: 1
    property var digits: []
    // For each digit the number of its group, or -1 for a calm one.
    property var groups: []
    // The bin of each group on the wall, by its number.
    property var bound: ({})
    property var sorted: [0, 0, 0, 0]
    property int made: 0

    readonly property int found: sorted.reduce((sum, count) => sum + count, 0)
    readonly property bool done: found >= total

    // 0 to 1, always the same row of them for a seed.
    function chance() {
        seed = (seed * 48271) % 2147483647;
        return seed / 2147483647;
    }

    function start(number) {
        seed = Math.max(1, Math.floor(Math.abs(number)) % 2147483646);
        made = 0;
        bound = {};
        sorted = Array(bins).fill(0);
        digits = Array.from({ length: columns * rows }, () => Math.floor(chance() * 10));
        groups = Array(columns * rows).fill(-1);
        for (let i = 0; i < together; i++)
            hide();
    }

    // Another group of four to eight neighbours, away from the others and the edge.
    function hide() {
        if (made >= total)
            return;
        const all = groups.slice();
        const free = cell => cell >= 0 && all[cell] < 0 && around(cell).every(other => all[other] < 0 || all[other] === made);
        let cells = [];

        for (let attempt = 0; attempt < 200 && cells.length < 4; attempt++) {
            const x = 1 + Math.floor(chance() * (columns - 2));
            const y = 1 + Math.floor(chance() * (rows - 2));
            const size = 4 + Math.floor(chance() * 5);

            cells.forEach(cell => all[cell] = -1);
            cells = [];
            if (!free(y * columns + x))
                continue;
            cells.push(y * columns + x);
            all[cells[0]] = made;
            for (let grow = 0; grow < 40 && cells.length < size; grow++) {
                const near = beside(cells[Math.floor(chance() * cells.length)]);
                const next = near[Math.floor(chance() * near.length)];

                if (free(next)) {
                    cells.push(next);
                    all[next] = made;
                }
            }
        }
        if (cells.length < 4)
            return;
        groups = all;
        bound = Object.assign({}, bound, { [made]: made % bins });
        made++;
    }

    function beside(cell) {
        return around(cell).filter(other => other % columns === cell % columns || Math.floor(other / columns) === Math.floor(cell / columns));
    }

    function around(cell) {
        const x = cell % columns;
        const y = Math.floor(cell / columns);
        const cells = [];

        for (let dy = -1; dy <= 1; dy++)
            for (let dx = -1; dx <= 1; dx++)
                if ((dx !== 0 || dy !== 0) && x + dx >= 0 && x + dx < columns && y + dy >= 0 && y + dy < rows)
                    cells.push((y + dy) * columns + x + dx);
        return cells;
    }

    function cellsOf(group) {
        return groups.reduce((cells, other, cell) => other === group ? cells.concat(cell) : cells, []);
    }

    // The group is in its bin: new digits, and somebody else is afraid now.
    function take(group) {
        if (group < 0 || bound[group] === undefined)
            return;
        const bin = bound[group];
        const next = digits.slice();
        const left = Object.assign({}, bound);

        cellsOf(group).forEach(cell => next[cell] = Math.floor(chance() * 10));
        delete left[group];
        digits = next;
        groups = groups.map(other => other === group ? -1 : other);
        bound = left;
        sorted = sorted.map((count, index) => index === bin ? count + 1 : count);
        hide();
    }

    // --- what it was for ---------------------------------------------------------------------
    // How loyal every home of a building is, from 0, a fanatic, to 4, a rebel. wildpaper knows
    // nothing of it: the dice decide, and the next test of the same building finds others.
    // `wanted`: the number of the home whose resident is a rebel for certain, or -1.
    function loyalty(dice, homes, wanted) {
        const limits = [0.12, 0.44, 0.78, 0.94, 1];
        let state = Math.max(1, Math.floor(Math.abs(dice)) % 2147483646);
        const roll = () => {
            state = (state * 48271) % 2147483647;
            return state / 2147483647;
        };

        roll();
        // Some days are better than others.
        const mood = Math.pow(2, roll() * 1.4 - 0.7);
        const levels = Array.from({ length: homes }, () => {
            const value = Math.pow(roll(), mood);

            return limits.findIndex(limit => value <= limit);
        });

        if (wanted >= 0 && wanted < homes)
            levels[wanted] = 4;
        return levels;
    }

    // The file for `wildpaper light --file`: the colour of every home, "3-1" for "b20-3-1",
    // and on the edges that of the most. Of two that are as many, the more loyal.
    function light(building, addresses, levels) {
        const counts = tally(levels);
        const file = { building: building.name, "for": "5m" };

        if (building.edges !== false)
            file.edges = colors[counts.indexOf(Math.max(...counts))];
        file.windows = {};
        colors.forEach((color, level) => {
            const homes = addresses.filter((address, index) => levels[index] === level).map(address => address.split("-").slice(1).join("-"));

            if (homes.length > 0)
                file.windows[color] = homes;
        });
        // One line for a colour, so that somebody can read and change it.
        return JSON.stringify(file, null, 2).replace(/\[[^\]]*\]/g, list => list.replace(/\s+/g, " ")) + "\n";
    }

    // Whether its light would be seen. A wildpaper that does not say it is believed.
    function visible(building) {
        return building.shown === undefined || building.shown > 0;
    }

    // Large enough to be more than dots.
    function clear(building) {
        return visible(building) && (building.window_px === undefined || building.window_px >= 5);
    }

    function tally(levels) {
        return [0, 1, 2, 3, 4].map(level => levels.filter(other => other === level).length);
    }

    // The nearest digit that is afraid, for a hint. -1 when there is none.
    function nearest(cell) {
        const far = other => Math.hypot(other % columns - cell % columns, Math.floor(other / columns) - Math.floor(cell / columns));

        return groups.reduce((best, group, other) => group >= 0 && (best < 0 || far(other) < far(best)) ? other : best, -1);
    }
}
