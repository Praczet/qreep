import QtQuick
import QtTest
import "../modules/bymyheart"

TestCase {
    name: "ByMyHeartCues"

    ByMyHeartCues {
        id: cues
    }

    readonly property var steps: [{ text: "“The tea - is cold.”" }, { text: "Who made it?" }]
    readonly property var words: cues.words(steps)

    function looks(stage) {
        return words.map((word, index) => cues.look(word, index, stage, 0));
    }

    function test_words_know_their_step_and_place() {
        compare(words.map(word => word.text), ["“The", "tea", "-", "is", "cold.”", "Who", "made", "it?"]);
        compare(words.map(word => word.step), [0, 0, 0, 0, 0, 1, 1, 1]);
        compare(words.map(word => word.place), [0, 1, -1, 2, 3, 0, 1, 2]);
    }

    function test_a_poem_breaks_between_lines_and_prose_does_not() {
        compare(cues.cells(words, false).map(cell => cell.number), [0, 1, 2, 3, 4, 5, 6, 7]);
        compare(cues.cells(words, true).map(cell => cell.number), [0, 1, 2, 3, 4, -1, 5, 6, 7]);
    }

    function test_stages_leave_less_and_less() {
        verify(looks(0).every(look => look === "full"));
        compare(looks(2), ["letter", "letter", "full", "letter", "letter", "letter", "letter", "letter"]);
        compare(looks(3), ["full", "gap", "none", "gap", "gap", "full", "gap", "gap"]);
        verify(looks(4).every(look => look === "none"));
    }

    function test_thin_keeps_first_words_and_changes_with_the_round() {
        const long = cues.words([{ text: "one two three four five six seven eight nine ten eleven twelve" }]);
        const look = round => long.map((word, index) => cues.look(word, index, 1, round)).join();
        const gaps = look(0).split("gap").length - 1;

        verify(gaps > 2 && gaps < 10, gaps);
        verify(look(0).startsWith("full"));
        compare(look(0), look(0));
        verify(look(0) !== look(1));
    }

    function test_first_letter_keeps_the_quote_and_accents() {
        compare(cues.letter("“The"), "“T");
        compare(cues.letter("été"), "é");
        compare(cues.letter("17th"), "1");
    }

    function test_next_hidden_skips_what_you_uncovered() {
        compare(cues.nextHidden(words, 0, 4, 0, {}), 0);
        compare(cues.nextHidden(words, 0, 4, 0, { 0: "peek", 1: "peek" }), 3);
        compare(cues.nextHidden(words, 0, 3, 0, {}), 1);
        compare(cues.nextHidden(words, 0, 0, 0, {}), -1);
        compare(cues.nextHidden(words, 2, 4, 0, {}), -1);
    }
}
