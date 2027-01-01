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
        compare(looks(3), ["letter", "letter", "full", "letter", "letter", "letter", "letter", "letter"]);
        compare(looks(4), ["full", "gap", "none", "gap", "gap", "full", "gap", "gap"]);
        verify(looks(5).every(look => look === "none"));
    }

    function test_thin_keeps_first_words_and_changes_with_the_round() {
        const long = cues.words([{ text: "one two three four five six seven eight nine ten eleven twelve" }]);
        const look = round => long.map((word, index) => cues.look(word, index, 2, round)).join();
        const gaps = look(0).split("gap").length - 1;

        verify(gaps > 2 && gaps < 10, gaps);
        verify(look(0).startsWith("full"));
        compare(look(0), look(0));
        verify(look(0) !== look(1));
        // The step before takes the same words, but leaves their first letter.
        compare(long.map((word, index) => cues.look(word, index, 1, 0)).join(), look(0).replace(/gap/g, "letter"));
    }

    function test_first_letter_keeps_the_quote_and_accents() {
        compare(cues.letter("“The"), "“T");
        compare(cues.letter("été"), "é");
        compare(cues.letter("17th"), "1");
    }

    function test_next_hidden_skips_what_you_uncovered() {
        compare(cues.nextHidden(words, 0, 5, 0, {}), 0);
        compare(cues.nextHidden(words, 0, 5, 0, { 0: "peek", 1: "peek" }), 3);
        compare(cues.nextHidden(words, 0, 4, 0, {}), 1);
        compare(cues.nextHidden(words, 0, 0, 0, {}), -1);
        compare(cues.nextHidden(words, 2, 5, 0, {}), -1);
    }

    function test_every_code_block_gets_its_own_pane() {
        const line = start => ({ text: "x", kind: "code", start: start, silent: true });
        const text = { text: "words", kind: "", start: true };
        const panes = steps => cues.panes(cues.cells(cues.words(steps), false));

        compare(panes([text]), []);
        // A block that began on the passage before, then text, then two blocks in a row.
        compare(panes([line(false), line(false), text, line(true), line(false), line(true)]), [{ first: 0, last: 1 }, { first: 5, last: 6 }, { first: 8, last: 8 }]);
    }

    function test_columns_fit_the_page() {
        const column = (letters, word) => ({ letters: letters, word: word, align: "" });

        // Room for all: as wide as they want to be.
        compare(cues.widths([column(10, 5), column(20, 5)], 1000, 10), [100, 200]);
        // The narrow one keeps its width, and the others share the rest.
        compare(cues.widths([column(10, 5), column(200, 5), column(300, 5)], 1000, 10), [100, 450, 450]);
        // A long word is not broken when that can be helped.
        compare(cues.widths([column(90, 20), column(900, 5), column(900, 5)], 400, 10), [200, 100, 100]);
        compare(cues.widths([], 400, 10), []);
    }

    function test_headings_are_stations() {
        const head = (text, level) => ({ kind: "heading", text: text, level: level });
        const words = { kind: "text", text: "words" };
        const stations = cues.contents({ title: "File", passages: [[words], [head("One", 2), words], [words], [words, head("Deep", 4), words], [head("Two", 2), words], [words]] });

        compare(stations.map(one => one.text + one.track + one.passage), ["File00", "One01", "Deep13", "Two04"]);
        compare([0, 1, 2, 3, 4, 5].map(passage => cues.travelled(stations, passage, 6)), [0, 1, 1.5, 2, 3, 3.5]);
        // There and back: the wave and the line are the same way.
        [0, 0.5, 1, 1.2, 2, 2.9, 3, 4, 4.4, 5].forEach(passage => fuzzyCompare(cues.passageAt(stations, cues.travelled(stations, passage, 6), 6), passage, 0.001));
        compare([cues.raised(0, 0, 4), cues.raised(0, 4, 4), cues.raised(1, 0, 4), cues.raised(1, 4, 4)], [0, 0, 1, 1]);
        verify(cues.raised(0.5, 0, 4) > cues.raised(0.5, 4, 4));
        compare([cues.mainStation(stations, 2, 1), cues.mainStation(stations, 2, -1), cues.mainStation(stations, 3, 1), cues.mainStation(stations, 0, -1)], [3, 1, 3, 0]);

        const stops = cues.stops(stations, [60, 40], 50);
        compare(stops.map(one => [one.x, one.y]), [[0, 0], [0, 60], [50, 100], [0, 160]]);
        compare(cues.onRail(stops, 1.5), Qt.point(25, 80));
        compare(cues.rail(4, 2, place => cues.onRail(stops, place)).pop(), Qt.point(50, 100));
        compare(cues.rail(4, 99, place => cues.onRail(stops, place)).pop().y, 182);
        compare(cues.contents({ title: "Bare", passages: [[words]] }).length, 1);
        compare(cues.travelled([], 0, 0), 0);
    }

    function test_a_file_brings_code_lists_and_styles() {
        const words = cues.words([
            { text: "Use the - pot.", kind: "", level: 0, start: true, styles: ["", "", "", "b"] },
            { text: "• deep", kind: "item", level: 1, start: true },
            { text: "boil  2", kind: "code", start: true, silent: true }
        ]);
        compare(words.map(word => word.text), ["Use", "the", "-", "pot.", "•", "deep", "boil  2"]);
        compare(words[3].style, "b");
        // A line of code is one piece and cannot be clicked.
        compare([words[6].spoken, words[6].kind], [false, "code"]);
        const cells = cues.cells(words, false);
        compare(cells.map(cell => cell.number), [0, 1, 2, 3, -1, -1, 4, 5, -1, 6]);
        compare([cells[4].word.gap, cells[5].word.indent, cells[8].word.gap], [4, 34, 32]);
    }
}
