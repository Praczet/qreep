import QtQuick

// The word in pieces, plus a few fakes that sound right. Pieces go wherever you
// like; Enter checks the finished word. Correct ones lock, the rest go back, and
// each wrong check costs a life. Without the fakes this would be an anagram,
// which tests logic and leaves spelling alone.
QtObject {
    id: rootHabloPuzzleGame

    required property QtObject service
    property int maxLives: 5
    // Mox stays quiet until this many wrong checks in one word.
    property int remarkAfter: 2

    readonly property var fakeCounts: ({ easy: 1, normal: 2, hard: 3 })

    property string word: ""
    // As the card writes it, which is what the audio file is named after.
    property string spoken: ""
    // The correct cut, one string per slot.
    property var pieces: []
    // Everything on the board, shuffled: { text, fake }. The index is the tile's id.
    property var tiles: []
    // One per slot: a tile id or -1.
    // Fixed when the round starts: auto, your override or the Échelle's step.
    property string level: "easy"
    property var placed: []
    property var locked: []
    property int lives: maxLives
    property var mistakes: []
    property var tries: []
    // "" while playing, then exact, won (cost lives) or lost.
    property string verdict: ""
    property bool peeked: false
    property real startedAt: 0
    property var remark: null

    readonly property bool full: placed.length > 0 && placed.every(tile => tile >= 0)

    function start(card) {
        level = card ? service.puzzleLevelFor(card.word) : "easy";

        word = card ? service.clean(card.word) : "";
        spoken = card ? card.word : "";
        pieces = word.length > 0 ? cut(word, level) : [];

        const fakes = makeFakes(pieces, level);

        tiles = shuffled(pieces.map(text => ({ text: text, fake: false })).concat(fakes.map(text => ({ text: text, fake: true }))));
        placed = pieces.map(() => -1);
        locked = pieces.map(() => false);
        lives = maxLives;
        mistakes = [];
        tries = [];
        verdict = "";
        peeked = false;
        remark = null;
        startedAt = Date.now();
        service.pickScene();
    }

    function shuffled(items) {
        const copy = items.slice();

        for (let index = copy.length - 1; index > 0; index--) {
            const other = Math.floor(Math.random() * (index + 1));
            const held = copy[index];

            copy[index] = copy[other];
            copy[other] = held;
        }

        return copy;
    }

    function cut(text, level) {
        const letters = Array.from(text);

        if (level === "hard")
            return pairs(letters);

        const syllables = syllabify(letters);

        if (level === "easy")
            return fit(syllables, 2, 3);

        return fit(syllables, Math.min(5, Math.max(3, syllables.length + 1)), 5);
    }

    function pairs(letters) {
        const result = [];

        for (let index = 0; index < letters.length; index += 2)
            result.push(letters.slice(index, index + 2).join(""));

        return result;
    }

    // Good enough to cut where a reader would, not good enough to teach phonology.
    function syllabify(letters) {
        const rules = service.puzzleRules();
        const vowels = rules.vowels || "";
        const onsets = rules.onsets || [];
        const nuclei = [];

        letters.forEach((letter, index) => {
            if (vowels.indexOf(letter) < 0)
                return;

            const last = nuclei[nuclei.length - 1];

            if (last && last.end === index)
                last.end = index + 1;
            else
                nuclei.push({ start: index, end: index + 1 });
        });

        if (nuclei.length < 2)
            return [letters.join("")];

        const result = [];
        let start = 0;

        for (let index = 0; index + 1 < nuclei.length; index++) {
            const clusterStart = nuclei[index].end;
            const clusterEnd = nuclei[index + 1].start;
            const cluster = letters.slice(clusterStart, clusterEnd);
            let boundary = clusterEnd - 1;
            const mark = cluster.findIndex(letter => letter.toLowerCase() === letter.toUpperCase());

            if (mark >= 0)
                boundary = clusterStart + mark + 1;
            else if (cluster.length >= 2 && onsets.indexOf(cluster.slice(-2).join("")) >= 0)
                boundary = clusterEnd - 2;

            result.push(letters.slice(start, boundary).join(""));
            start = boundary;
        }

        result.push(letters.slice(start).join(""));
        return result;
    }

    function fit(parts, minimum, maximum) {
        const result = parts.slice();

        while (result.length > maximum) {
            let best = 0;

            for (let index = 1; index + 1 < result.length; index++) {
                if (result[index].length + result[index + 1].length < result[best].length + result[best + 1].length)
                    best = index;
            }

            result.splice(best, 2, result[best] + result[best + 1]);
        }

        while (result.length < minimum) {
            let longest = 0;

            result.forEach((part, index) => {
                if (Array.from(part).length > Array.from(result[longest]).length)
                    longest = index;
            });

            const letters = Array.from(result[longest]);

            if (letters.length < 2)
                break;

            const middle = Math.ceil(letters.length / 2);

            result.splice(longest, 1, letters.slice(0, middle).join(""), letters.slice(middle).join(""));
        }

        return result;
    }

    // Sound-alikes first, because that is the actual lesson. Swapped letters are
    // the fallback, for pieces the language pack has no opinion about.
    function candidates(piece, sameLength) {
        const size = Array.from(piece).length;
        const swapped = [];

        (service.puzzleRules().swaps || []).forEach(group => {
            // Longest match only, or the u inside "ou" gets swapped for another "ou".
            const from = group.slice().sort((one, two) => two.length - one.length).find(text => piece.indexOf(text) >= 0);

            if (from === undefined)
                return;

            const at = piece.indexOf(from);
            const rules = service.puzzleRules();
            const following = piece[at + from.length] || "";

            // The o in "ou" or "on" is not an o, whatever it looks like.
            if (from.length === 1 && (rules.vowels || "").indexOf(from) >= 0 && following !== "" && ((rules.vowels || "") + (rules.nasals || "")).indexOf(following) >= 0)
                return;

            group.forEach(to => {
                if (to !== from)
                    swapped.push(piece.slice(0, at) + to + piece.slice(at + from.length));
            });
        });

        const letters = Array.from(piece);
        const reversed = letters.length === 2 ? [letters[1] + letters[0]] : [];
        const fallback = letters.length > 2 ? [letters[0] + letters[2] + letters[1] + letters.slice(3).join("")] : reversed;

        return shuffled(swapped.filter(canBeSpelled)).concat(fallback).filter(text => text !== piece && (!sameLength || Array.from(text).length === size));
    }

    // Doubled consonants sit after a vowel and before a vowel or the piece's end.
    // A fake nobody would write teaches nothing: "vrr" is not a spelling mistake.
    function canBeSpelled(text) {
        const letters = Array.from(text);
        const vowels = service.puzzleRules().vowels || "";
        const isVowel = letter => vowels.indexOf(letter) >= 0;

        return letters.every((letter, index) => {
            if (letter !== letters[index + 1] || isVowel(letter))
                return true;

            return index > 0 && isVowel(letters[index - 1]) && (index + 2 >= letters.length || isVowel(letters[index + 2]));
        });
    }

    function makeFakes(correct, level) {
        const wanted = fakeCounts[level] || 1;
        const sameLength = level === "hard";
        const fakes = [];
        const order = shuffled(correct.filter(piece => Array.from(piece).length > 1));

        // One fake per piece before any piece gets a second.
        for (let round = 0; round < 3 && fakes.length < wanted; round++) {
            order.forEach(piece => {
                if (fakes.length >= wanted)
                    return;

                const pick = candidates(piece, sameLength).find(text => correct.indexOf(text) < 0 && fakes.indexOf(text) < 0);

                if (pick)
                    fakes.push(pick);
            });
        }

        return fakes;
    }

    function slotOf(tile) {
        return placed.indexOf(tile);
    }

    function isLocked(slot) {
        return locked[slot] === true;
    }

    // Dropped on a taken slot, the two swap places; a tile from the tray sends the
    // occupant back there.
    function place(tile, slot) {
        const from = slotOf(tile);

        if (verdict !== "" || slot < 0 || slot >= placed.length || isLocked(slot) || from === slot || (from >= 0 && isLocked(from)))
            return;

        const copy = placed.slice();
        const other = copy[slot];

        copy[slot] = tile;
        if (from >= 0)
            copy[from] = other;

        placed = copy;
    }

    function takeBack(tile) {
        const slot = slotOf(tile);

        if (verdict !== "" || slot < 0 || isLocked(slot))
            return;

        const copy = placed.slice();

        copy[slot] = -1;
        placed = copy;
    }

    // Click or number key: tray to the first gap, slot back to the tray.
    function tap(tile) {
        if (tile < 0 || tile >= tiles.length)
            return;

        if (slotOf(tile) >= 0)
            takeBack(tile);
        else
            place(tile, placed.indexOf(-1));
    }

    function undo() {
        for (let slot = placed.length - 1; slot >= 0; slot--) {
            if (placed[slot] >= 0 && !isLocked(slot)) {
                takeBack(placed[slot]);
                return;
            }
        }
    }

    // The word decides, not the tile: two identical pieces are interchangeable.
    function check() {
        if (verdict !== "" || !full)
            return;

        const assembled = placed.map(tile => tiles[tile].text).join("");

        tries = tries.concat([assembled]);

        if (assembled === word) {
            locked = placed.map(() => true);
            finish(mistakes.length > 0 ? "won" : "exact");
            return;
        }

        const wrong = [];
        const stay = placed.map((tile, slot) => {
            if (tiles[tile].text === pieces[slot])
                return true;

            wrong.push({ letter: tiles[tile].text, kind: tiles[tile].fake ? "fake" : "misplaced" });
            return false;
        });

        locked = stay;
        placed = placed.map((tile, slot) => stay[slot] ? tile : -1);
        mistakes = mistakes.concat(wrong);
        lives--;

        const lines = service.remarksFor("puzzle");

        if (maxLives - lives >= remarkAfter && lines.length > 0) {
            remark = lines[Math.floor(Math.random() * lines.length)];
            service.moxSay(remark.text);
        }

        if (lives <= 0) {
            reveal();
            finish("lost");
        }
    }

    function reveal() {
        const free = tiles.map((tile, index) => index).filter(index => !tiles[index].fake && placed.indexOf(index) < 0);

        placed = placed.map((tile, slot) => {
            if (tile >= 0)
                return tile;

            return free.splice(free.findIndex(index => tiles[index].text === pieces[slot]), 1)[0];
        });
    }

    function finish(result) {
        verdict = result;
        service.audio.say(spoken);
        service.logAttempt({
            task: "puzzle:" + level,
            word: word,
            typed: tries.join(" / "),
            verdict: result,
            mistakes: mistakes,
            peeked: peeked,
            durationMs: Date.now() - startedAt
        });
    }
}
