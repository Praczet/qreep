import QtQuick
import QtTest
import "../core"

TestCase {
    name: "SamePlace"

    SamePlace {
        id: same
    }

    function test_marks_and_punctuation_do_not_count() {
        compare(same.squash("• DONE Run borg-check, again."), "runborgcheckagain");
        compare(same.squash("3. Three"), "three");
    }

    function test_a_sentence_finds_its_paragraph() {
        compare(same.find(["One thing.", "First here. Then this one, too."], "Then this one, too.", 0, false), 1);
    }

    function test_a_paragraph_finds_its_first_sentence() {
        compare(same.find(["Else.", "• First here.", "Then this one."], "First here. Then this one.", 0, true), 1);
    }

    function test_the_section_decides_between_twins_and_then_all_of_it() {
        compare(same.find(["same words", "x", "same words"], "same words", 1, false), 2);
        compare(same.find(["only here", "x", "y"], "only here", 1, false), 0);
    }

    function test_a_table_row_is_found_by_its_beginning() {
        compare(same.find(["What Where", "KeePassXC vault  ~/.vaults/pra"], "KeePassXC vault  ~/.vaults/praczet.kdbx · passw", 0, false), 1);
    }

    function test_nothing_is_nothing() {
        compare(same.find(["a"], "----", 0, true), -1);
        compare(same.find([], "words", 0, true), -1);
        compare(same.heading(["", "Keys"], ""), -1);
        compare(same.heading(["", "Keys"], "keys"), 1);
    }
}
