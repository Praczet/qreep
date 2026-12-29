import QtQuick

// The shape of the drum the text is wrapped around: flat in front, where you read, and
// round above and below. No Quickshell in here: tests/tst_bymyheart_drum.qml.
QtObject {
    id: rootByMyHeartDrum

    // Half the height you see, and half the flat part.
    property real half: 300
    property real flat: 150
    // Tight enough to look round even when there is room to spare.
    property real roundest: 150
    readonly property real radius: Math.max(1, Math.min(roundest, half - flat))

    // Where a row lands that lies `distance` along the paper from the middle.
    // `squash` is how flat it looks from here, and also how much light it gets.
    function roll(distance) {
        const over = Math.abs(distance) - flat;

        if (over <= 0)
            return { y: distance, squash: 1, narrow: 1 };

        const angle = Math.min(Math.PI / 2, over / radius);
        const squash = Math.max(0, Math.cos(angle));

        return {
            y: Math.sign(distance) * (flat + radius * Math.sin(angle)),
            squash: squash,
            // What turns away is also a little farther off.
            narrow: 0.84 + 0.16 * squash
        };
    }

    // Middle of passage `index` along the paper, when the drum stands at `turn` (2.5 is
    // halfway from passage 2 to 3). Only the passages near `turn` need a height.
    function middle(index, turn, heights, gap) {
        const last = heights.length - 1;
        const base = Math.max(0, Math.min(last - 1, Math.floor(turn)));
        const between = from => ((heights[from] || 0) + (heights[from + 1] || 0)) / 2 + gap;
        let place = last > 0 ? -(turn - base) * between(base) : 0;

        for (let from = base; from < index; from += 1)
            place += between(from);
        for (let from = base; from > index; from -= 1)
            place -= between(from - 1);
        return place;
    }
}
