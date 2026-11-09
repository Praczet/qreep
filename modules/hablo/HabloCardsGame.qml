import QtQuick

// Revision, not a game: no lives, no scene, no Mox. "I know it" sends a card away
// for longer each time, "not yet" until tomorrow, and "totally not yet" comes back
// a few cards later in this same sitting.
QtObject {
    id: rootHabloCardsGame

    required property QtObject service
    // How many cards pass before a "totally not yet" returns.
    property int returnAfter: 3

    property var queue: []
    property bool revealed: false
    property real startedAt: 0

    readonly property var card: queue.length > 0 ? queue[0] : null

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

    function start(everything) {
        const now = Date.now();

        queue = shuffled(service.cards.filter(item => everything || service.nextDue(item.word) <= now));
        revealed = false;
        startedAt = now;
    }

    function reveal() {
        if (!card)
            return;

        revealed = true;
        service.audio.say(card.word);
    }

    // known | notyet | never
    function rate(verdict) {
        if (!card || !revealed)
            return;

        const rated = card;
        const rest = queue.slice(1);

        service.logAttempt({
            task: "flashcard",
            word: rated.word,
            typed: "",
            verdict: verdict,
            mistakes: [],
            peeked: false,
            durationMs: Date.now() - startedAt
        });

        if (verdict === "never")
            rest.splice(Math.min(returnAfter, rest.length), 0, rated);

        queue = rest;
        revealed = false;
        startedAt = Date.now();
    }
}
