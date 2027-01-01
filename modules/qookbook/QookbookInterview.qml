import QtQuick

// A recipe you tell from memory: what was asked, what you answered, and what you are typing. It lives in the service, so
// closing the page loses nothing. What needs the tool goes out as `wanted`, with "hold", "ask" or "forget".
//
// A talk is described in tools/qookbook/recipe_talk.py. Its last turn is the question that is open.
QtObject {
    id: rootQookbookInterview

    readonly property string first: "Which dish is it? Tell everything you remember about it, in any order and in any language."
    property var talk: null
    property string typed: ""
    // The next question is on its way. Nobody waits for it any more when this is false again.
    property bool asking: false
    readonly property string title: talk ? talk.title : ""
    readonly property bool hasAnswer: talk !== null && (typed.trim().length > 0 || talk.turns.slice(0, -1).some(turn => turn.answer.length > 0))

    signal wanted(string what, var talk)

    property Timer pause: Timer {
        interval: 1000
        onTriggered: rootQookbookInterview.wanted("hold", rootQookbookInterview.now())
    }

    // What there is now, with the half answer in it.
    function now(): var {
        return Object.assign({}, talk, { turns: talk.turns.slice(0, -1).concat([{ question: talk.turns[talk.turns.length - 1].question, answer: typed.trim() }]) });
    }

    function begin(words) {
        hold();
        asking = false;
        talk = { id: String(Date.now()), title: "", turns: [{ question: first, answer: "" }], have: [], enough: false };
        typed = "";
        if (words)
            type(words);
    }

    // One from the disk. What is here is newer.
    function take(found) {
        if (talk || !found)
            return;
        talk = found;
        typed = found.turns[found.turns.length - 1].answer;
    }

    function type(text) {
        typed = text;
        pause.restart();
    }

    // Before something else takes its place.
    function hold() {
        if (pause.running)
            wanted("hold", now());
        pause.stop();
    }

    // No answer means that you do not know.
    function answer() {
        if (asking || !hasAnswer)
            return;
        pause.stop();
        asking = true;
        wanted("ask", now());
    }

    function arrive(found) {
        asking = false;
        if (!found || !talk || found.id !== talk.id)
            return;
        talk = found;
        typed = "";
    }

    // To the answer before, to change it.
    function back() {
        if (asking || !talk || talk.turns.length < 2)
            return;
        const turns = talk.turns.slice(0, -1);

        talk = Object.assign({}, talk, { turns: turns, enough: false });
        type(turns[turns.length - 1].answer);
    }

    // It is no longer here. Returns what it was.
    function leave(): var {
        const was = now();

        pause.stop();
        asking = false;
        talk = null;
        typed = "";
        return was;
    }

    function forget() {
        if (talk)
            wanted("forget", leave());
    }
}
