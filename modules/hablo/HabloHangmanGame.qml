import QtQuick

// Hangman, the original rude version: a guess reveals every copy of the letter,
// and each miss adds a piece to the gallows. The level decides how much help
// you get and whether asking twice for the same wrong letter is punished.
QtObject {
    id: rootHabloHangmanGame

    required property QtObject service
    property int maxLives: 10
    // Mox stays quiet until this many misses in one word.
    property int remarkAfter: 3

    readonly property var rules: ({
            easy: { shapes: true, markWrong: true, punishRepeat: false },
            normal: { shapes: false, markWrong: true, punishRepeat: false },
            hard: { shapes: false, markWrong: false, punishRepeat: false },
            extreme: { shapes: false, markWrong: false, punishRepeat: true }
        })
    // Fixed when the round starts, so a word climbing a rung does not change the
    // rules of the round it just finished.
    property string level: "easy"
    readonly property var rule: rules[level] || rules.easy

    property string word: ""
    property var letters: []
    // One per letter: "" (hidden), ok, accent, fixed (punctuation), missing.
    property var states: []
    property int lives: maxLives
    // Compared without accents: e and é are one guess.
    property var guessedBases: []
    property var wrongBases: []
    property var mistakes: []
    property string typed: ""
    // "" while playing, then exact, won (cost lives) or lost.
    property string verdict: ""
    property bool peeked: false
    property real startedAt: 0
    property var remark: null

    function start(card) {
        level = card ? service.hangmanLevelFor(card.word) : "easy";
        word = card ? card.word : "";
        letters = card ? Array.from(service.clean(card.word)) : [];
        // Apostrophes and hyphens are not worth a life.
        states = letters.map(letter => isLetter(letter) ? "" : "fixed");
        lives = maxLives;
        guessedBases = [];
        wrongBases = [];
        mistakes = [];
        typed = "";
        verdict = "";
        peeked = false;
        remark = null;
        startedAt = Date.now();
        // Last, so the new scene is created with the round already reset.
        service.pickScene();
    }

    function isLetter(character) {
        return character.toLowerCase() !== character.toUpperCase();
    }

    // Right or wrong: a spent guess, for this key and all its accents.
    function isUsed(key) {
        const base = service.withoutAccent(key);

        return wrongBases.indexOf(base) >= 0 || guessedBases.indexOf(base) >= 0;
    }

    function press(raw) {
        const letter = service.clean(raw);

        if (verdict !== "" || letters.length === 0 || Array.from(letter).length !== 1 || !isLetter(letter))
            return;

        const base = service.withoutAccent(letter);

        if (guessedBases.indexOf(base) >= 0)
            return;

        if (letters.some(candidate => service.withoutAccent(candidate) === base))
            reveal(letter, base);
        else
            miss(letter, base);
    }

    function reveal(letter, base) {
        typed += letter;
        guessedBases = guessedBases.concat([base]);
        states = states.map((state, index) => service.withoutAccent(letters[index]) === base ? (letters[index] === letter ? "ok" : "accent") : state);

        if (states.every(state => state !== ""))
            finish(mistakes.length > 0 ? "won" : "exact");
    }

    function miss(letter, base) {
        const repeated = wrongBases.indexOf(base) >= 0;

        if (repeated && !rule.punishRepeat)
            return;

        typed += letter;
        mistakes = mistakes.concat([{ letter: letter, kind: repeated ? "repeat" : "wrong" }]);
        if (!repeated)
            wrongBases = wrongBases.concat([base]);

        lives--;

        const lines = service.remarksFor("hangman");

        if (mistakes.length >= remarkAfter && lines.length > 0) {
            remark = lines[Math.floor(Math.random() * lines.length)];
            service.moxSay(remark.text);
        }

        if (lives <= 0)
            finish("lost");
    }

    function finish(result) {
        if (result === "lost")
            states = states.map(state => state === "" ? "missing" : state);

        verdict = result;
        service.audio.say(word);
        service.logAttempt({
            task: "hangman:" + level,
            word: word,
            typed: typed,
            verdict: result,
            mistakes: mistakes,
            peeked: peeked,
            durationMs: Date.now() - startedAt
        });
    }
}
