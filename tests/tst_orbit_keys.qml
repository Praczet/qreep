import QtQuick
import QtTest
import "../modules/orbit/OrbitLayout.js" as OrbitLayout

TestCase {
    name: "OrbitKeys"

    function mark(name, letters) {
        return OrbitLayout.keyMarkup(name, letters, "red").replace(/<u><b><font color="red">(.)<\/font><\/b><\/u>/g, "[$1]");
    }

    function test_marks_data() {
        return [
            { tag: "first letter", name: "Docs", letters: "d", marked: "[D]ocs" },
            { tag: "inside the word", name: "Downloads", letters: "w", marked: "Do[w]nloads" },
            { tag: "a capital first", name: "DBeaver", letters: "b", marked: "D[B]eaver" },
            { tag: "a word start first", name: "Where was I?", letters: "w", marked: "[W]here was I?" },
            { tag: "two letters", name: "Kitty", letters: "ki", marked: "[K][i]tty" },
            { tag: "apart", name: "Qreep", letters: "qp", marked: "[Q]ree[p]" },
            { tag: "second word", name: "At work", letters: "w", marked: "At [w]ork" },
            { tag: "escaped", name: "R&D <x>", letters: "d", marked: "R&amp;[D] &lt;x&gt;" }
        ];
    }

    function test_marks(data) {
        compare(mark(data.name, data.letters), data.marked);
    }

    function test_missing_letter_marks_nothing() {
        compare(OrbitLayout.keyMarkup("Docs", "z", "red"), "");
        compare(OrbitLayout.keyMarkup("Docs", "", "red"), "");
    }
}
