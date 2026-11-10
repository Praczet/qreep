import QtQuick

// One word, three definitions, one of them right. A round is a set of words and
// the scene runs across the whole set, one life per wrong pick. Unrelated wrong
// answers are other cards' definitions; close ones are the real definitions of
// neighbouring words, so they are wrong by construction instead of by hope.
QtObject {
    id: rootHabloDefinitionGame

    required property QtObject service
    property int maxLives: 4
    property int setLength: 10
    // Mox stays quiet until this many wrong picks in one set.
    property int remarkAfter: 1

    property var order: []
    property int position: 0
    property var card: null
    // What this word is being played at: easy, normal or hard.
    property string level: "easy"
    // Shuffled: { text, en, word, correct, close }.
    property var options: []
    property int picked: -1
    property int lives: maxLives
    property int wrongPicks: 0
    // "" while playing, then exact, won (cost lives) or lost.
    property string verdict: ""
    property bool peeked: false
    property real startedAt: 0
    property var remark: null
    // One entry per answered word of this set, for the summary at the end:
    // { word, definition, en, correct }.
    property var results: []

    readonly property bool answered: picked >= 0
    readonly property int total: order.length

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

    function start() {
        order = shuffled(service.cards).slice(0, setLength);
        position = 0;
        lives = maxLives;
        wrongPicks = 0;
        results = [];
        verdict = "";
        remark = null;
        service.pickScene();
        deal();
    }

    // The card list changed. A set nobody has touched yet just starts again, as
    // before; a set in progress only loses the cards that were thrown away.
    function sync() {
        const words = service.cards.map(item => item.word);
        const kept = order.filter(item => words.indexOf(item.word) >= 0);
        const touched = position > 0 || answered || verdict !== "";

        if (kept.length === order.length) {
            if (!touched)
                start();
            return;
        }

        if (kept.length === 0) {
            start();
            return;
        }

        const current = card;
        const stillHere = current && words.indexOf(current.word) >= 0;

        position = order.slice(0, position).filter(item => words.indexOf(item.word) >= 0).length;
        order = kept;

        if (stillHere) {
            // Its wrong answers may have been the thrown card's definition.
            if (!answered)
                roll();
            return;
        }

        // The thrown card was the last one: a fresh set beats an empty screen.
        if (position >= order.length) {
            start();
            return;
        }

        deal();
    }

    function deal() {
        card = order.length > 0 ? order[position] : null;
        picked = -1;
        peeked = false;
        startedAt = Date.now();
        roll();
    }

    // Also runs when the level button changes before you have answered.
    function roll() {
        if (!card || answered)
            return;

        level = service.definitionLevelFor(card.word);

        const closeWanted = level === "hard" ? 2 : level === "normal" ? 1 : 0;
        const close = shuffled(card.near || []).slice(0, closeWanted).map(item => ({ text: item.text, en: item.en, word: item.word, correct: false, close: true }));
        const others = shuffled(service.cards.filter(other => other.word !== card.word)).slice(0, 2 - close.length).map(other => ({ text: other.definition, en: other.englishDefinition, word: other.word, correct: false, close: false }));

        options = shuffled([{ text: card.definition, en: card.englishDefinition, word: card.word, correct: true, close: false }].concat(close, others));
    }

    function pick(index) {
        if (verdict !== "" || answered || index < 0 || index >= options.length)
            return;

        picked = index;
        service.audio.say(card.word);

        const choice = options[index];

        service.logAttempt({
            task: "definition:" + level,
            word: card.word,
            typed: choice.word,
            verdict: choice.correct ? "exact" : "wrong",
            mistakes: choice.correct ? [] : [{ letter: choice.word, kind: choice.close ? "close" : "unrelated" }],
            peeked: peeked,
            durationMs: Date.now() - startedAt
        });

        results = results.concat([{
                word: card.word,
                definition: card.definition,
                en: card.englishDefinition,
                correct: choice.correct
            }]);

        if (choice.correct)
            return;

        wrongPicks++;
        lives--;

        const lines = service.remarksFor("definition");

        if (wrongPicks >= remarkAfter && lines.length > 0) {
            remark = lines[Math.floor(Math.random() * lines.length)];
            service.moxSay(remark.text);
        }

        if (lives <= 0)
            verdict = "lost";
    }

    function advance() {
        if (verdict !== "") {
            start();
            return;
        }

        if (!answered)
            return;

        if (position + 1 >= order.length) {
            verdict = wrongPicks > 0 ? "won" : "exact";
            return;
        }

        position++;
        deal();
    }
}
