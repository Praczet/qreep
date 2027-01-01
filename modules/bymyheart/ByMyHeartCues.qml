import QtQuick

// What is left of the text at each stage. No Quickshell in here, so qmltestrunner can
// load it: tests/tst_bymyheart_cues.qml.
QtObject {
    id: rootByMyHeartCues

    readonly property var stages: ["Read", "Thin letters", "Thin", "Letters", "First words", "Nothing"]

    // Every word of a passage in order. `step` is the sentence or line it belongs to,
    // `place` its number in there. A dash is a word that is never asked for.
    function words(steps) {
        const found = [];

        steps.forEach((step, index) => {
            let place = 0;
            let number = 0;
            // One line of code, or one row of a table: it stays in one piece.
            if (step.kind === "code") {
                found.push({ text: step.text, step: index, place: -1, spoken: false, kind: "code", start: step.start, html: step.html || "" });
                return;
            }
            if (step.kind === "table") {
                found.push({ text: step.text, step: index, place: -1, spoken: false, kind: "table", start: step.start, cells: step.cells, columns: step.columns, head: step.head === true });
                return;
            }
            for (const text of String(step.text || step).split(/\s+/).filter(part => part.length > 0)) {
                const spoken = firstLetter(text) >= 0;
                const word = { text: text, step: index, place: spoken ? place : -1, spoken: spoken };
                if (step.kind !== undefined) {
                    word.kind = step.kind;
                    word.level = step.level;
                    word.style = step.styles ? step.styles[number] || "" : "";
                    word.start = step.start && number === 0;
                    if (step.state)
                        word.state = step.state;
                }
                found.push(word);
                number += 1;
                if (spoken)
                    place += 1;
            }
        });
        return found;
    }

    // What the page lays out: the words, and in a poem an empty full-width cell between
    // two lines, which pushes the next word to a new row. Its number is -1.
    function cells(words, verse) {
        const found = [];

        words.forEach((word, index) => {
            if (verse && index > 0 && words[index - 1].step !== word.step)
                found.push({ number: -1, word: { text: "", step: word.step, place: -1, spoken: false } });
            // In a file: air before a new block, and room in front of a deeper list item.
            if (word.start && index > 0)
                found.push({ number: -1, word: { text: "", step: word.step, place: -1, spoken: false, gap: solid(word) || solid(words[index - 1]) ? 32 : word.kind === "item" ? 4 : 18 } });
            if (word.start && word.kind === "item" && word.level > 0)
                found.push({ number: -1, word: { text: "", step: word.step, place: -1, spoken: false, indent: word.level * 34 } });
            found.push({ number: index, word: word });
        });
        return found;
    }

    // The headings of a file, its title first: [{text, track, passage, step}]. The highest level
    // below the title is the main track, 0.
    function contents(text) {
        const found = [];

        text.passages.forEach((steps, passage) => steps.forEach((step, at) => {
            if (step.kind === "heading")
                found.push({ text: step.text, level: step.level, passage: passage, step: at });
        }));
        const levels = [...new Set(found.map(one => one.level))].sort((a, b) => a - b);

        return [{ text: text.title, track: 0, passage: 0, step: 0 }].concat(found.map(one => ({ text: one.text, track: Math.min(3, levels.indexOf(one.level)), passage: one.passage, step: one.step })));
    }

    // How far you are: 2 is at station 2, 2.5 halfway to the next one.
    function travelled(stations, passage, count) {
        // The first one in front of you, or else the last one you have passed.
        const here = stations.findIndex((one, at) => at > 0 && one.passage === passage);

        if (here > 0 || stations.length === 0)
            return Math.max(0, here);
        const last = stations.reduce((found, one, at) => one.passage < passage || at === 0 ? at : found, 0);
        const next = stations[last + 1];

        const end = next ? next.passage : count - 1;

        return last + (passage - stations[last].passage) / Math.max(1, end - stations[last].passage) * (next ? 1 : 0.5);
    }

    // The other way round: the passage at a place of the line, so the wave can become the line.
    function passageAt(stations, place, count) {
        const at = Math.max(0, Math.min(stations.length - 1, Math.floor(place)));
        const from = stations[at]?.passage ?? 0;
        const next = stations[at + 1];

        return next ? from + (next.passage - from) * (place - at) : from + (count - 1 - from) * Math.min(1, (place - at) * 2);
    }

    // How far a place of the line has come while it stands up: its beginning goes first.
    function raised(presence, place, length) {
        const part = Math.max(0, Math.min(1, presence * 1.35 - 0.35 * place / Math.max(1, length)));

        return part * part * (3 - 2 * part);
    }

    // The nearest station on the main track, up or down.
    function mainStation(stations, from, step) {
        for (let at = from + step; at >= 0 && at < stations.length; at += step) {
            if (stations[at].track === 0)
                return at;
        }
        return step < 0 ? 0 : from;
    }

    // Where the stations stand: [{x, y}]. `gaps` is the room above one, on the main track and off it.
    function stops(stations, gaps, trackGap) {
        let y = 0;

        return stations.map((one, at) => {
            if (at > 0)
                y += gaps[Math.min(one.track, 1)];
            return { x: one.track * trackGap, y: y };
        });
    }

    // A point of the line; it swings from track to track between two stations.
    function onRail(stops, place) {
        if (stops.length === 0)
            return Qt.point(0, 0);
        const at = Math.max(0, Math.min(stops.length - 1, Math.floor(place)));
        const from = stops[at];
        const to = stops[at + 1];
        const part = place - at;

        if (part <= 0)
            return Qt.point(from.x, from.y);
        // After the last one a little more, for what is read below it.
        if (!to)
            return Qt.point(from.x, from.y + 44 * Math.min(1, part));
        // Straight down, over in the middle, and down again.
        const t = Math.max(0, Math.min(1, (part - 0.2) / 0.6));
        return Qt.point(from.x + (to.x - from.x) * t * t * (3 - 2 * t), from.y + (to.y - from.y) * part);
    }

    // The line from the first station to `end`; `spot(place)` is a point of it.
    function rail(count, end, spot) {
        const found = [];
        const last = Math.max(0, Math.min(end, count - 0.5));
        const grain = Math.max(8, Math.min(60, Math.round(600 / Math.max(1, count))));

        for (let step = 0; step / grain < last; step++)
            found.push(spot(step / grain));
        found.push(spot(last));
        return found;
    }

    // What lies on a pane, line by line.
    function solid(word) {
        return word.kind === "code" || word.kind === "table";
    }

    // How wide the columns of a table are, in pixels. What is narrow keeps its width, and the wide
    // ones share what is left; but no column is narrower than its longest word, if that can be.
    function widths(columns, room, letter) {
        const wanted = columns.map(column => Math.ceil(Math.max(2, column.letters) * letter));
        const least = columns.map(column => Math.ceil(Math.min(column.word, 24) * letter));
        const found = wanted.slice();
        const open = new Set(columns.keys());
        let left = room;

        while (open.size > 0) {
            const share = Math.floor(left / open.size);
            const settled = [...open].filter(at => wanted[at] <= share || least[at] >= share);
            if (settled.length === 0) {
                open.forEach(at => found[at] = share);
                break;
            }
            for (const at of settled) {
                found[at] = Math.min(wanted[at], Math.max(share, least[at]));
                left -= found[at];
                open.delete(at);
            }
        }
        return found;
    }

    // The code blocks and tables of a passage: [{first, last}], places in `cells`.
    function panes(cells) {
        const found = [];

        cells.forEach((cell, place) => {
            if (!solid(cell.word))
                return;
            if (cell.word.start || found.length === 0 || found[found.length - 1].last !== place - 1)
                found.push({ first: place, last: place });
            else
                found[found.length - 1].last = place;
        });
        return found;
    }

    // "full", "letter", "gap" (hidden, its place is drawn) or "none" (hidden, no trace).
    // `round` picks which words the thin stages take, so a second try has other holes. Both
    // take the same ones: first they leave their letter, then nothing.
    function look(word, index, stage, round) {
        if (stage <= 0)
            return "full";
        if (stage <= 2)
            return !word.spoken || word.place === 0 || scatter(index, round) >= 0.5 ? "full" : stage === 1 ? "letter" : "gap";
        if (stage === 3)
            return word.spoken ? "letter" : "full";
        if (stage === 4)
            return word.place === 0 ? "full" : word.spoken ? "gap" : "none";
        return "none";
    }

    // The first letter with anything before it, such as an opening quote.
    function letter(text) {
        return String(text).slice(0, firstLetter(text) + 1) || String(text);
    }

    // Where the first letter or digit is, or -1. QML has no \p{L}: a letter is what has
    // a capital, which holds for every language the lector reads.
    function firstLetter(text) {
        return Array.from(String(text)).findIndex(sign => sign.toLowerCase() !== sign.toUpperCase() || (sign >= "0" && sign <= "9"));
    }

    // 0..1, the same every time for the same word and round.
    function scatter(index, round) {
        const value = Math.sin((index + 1) * 12.9898 + (round + 1) * 78.233) * 43758.5453;

        return value - Math.floor(value);
    }

    // The next word a stuck reciter needs in this step, or -1.
    function nextHidden(words, step, stage, round, revealed) {
        for (let index = 0; index < words.length; index += 1) {
            const word = words[index];
            if (word.step === step && word.spoken && !revealed[index] && look(word, index, stage, round) !== "full")
                return index;
        }
        return -1;
    }

    // Dots on a gentle wave, as fractions of the width and the height.
    function wavePoint(at, count) {
        return { x: count < 2 ? 0.5 : at / (count - 1), y: 0.5 - Math.sin(at * 1.15 + 0.6) * 0.5 };
    }
}
