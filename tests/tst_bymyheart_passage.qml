import QtQuick
import QtTest
import "../modules/bymyheart"

// Where the words land on the page.
TestCase {
    id: testCase

    name: "ByMyHeartPassage"
    width: 800
    height: 400
    visible: true
    when: windowShown

    ByMyHeartCues {
        id: cues
    }

    QtObject {
        id: st

        readonly property int longPassage: 95
        readonly property int textPixelSize: 30
        readonly property int smallTextPixelSize: 24
        readonly property real lineHeight: 1.7
        readonly property int dissolveDuration: 0
        readonly property color textColor: "white"
        readonly property color peekColor: "blue"
        readonly property color accentColor: "green"
        readonly property color gapColor: "grey"
    }

    ByMyHeartPassage {
        id: passage

        width: 800
        st: st
        cues: cues
        steps: [{ text: "The kettle sings," }, { text: "and so do I." }]
    }

    function test_a_poem_has_a_row_per_line_and_prose_flows_on() {
        passage.verseText = false;
        tryCompare(passage, "implicitHeight", 51);
        passage.verseText = true;
        tryCompare(passage, "implicitHeight", 51 + 1 + 51);
    }

    // Every drawn gap, in order, with whether it is the one you owe.
    function owed(item) {
        let found = [];

        for (const child of item.children) {
            if (child.objectName === "gap")
                found.push(child.owed);
            found = found.concat(owed(child));
        }
        return found;
    }

    function test_only_the_next_word_is_marked() {
        passage.verseText = true;
        passage.stage = 0;
        passage.cursor = -1;
        compare(owed(passage).filter(mark => mark).length, 0);
        passage.stage = 4;
        passage.cursor = 0;
        compare(owed(passage).filter(mark => mark).length, 1);
        compare(owed(passage)[0], true);
    }

    function test_the_text_stands_still_while_it_fades() {
        passage.verseText = false;
        for (let stage = 0; stage < 5; stage += 1) {
            passage.stage = stage;
            tryCompare(passage, "implicitHeight", 51);
        }
    }
}
