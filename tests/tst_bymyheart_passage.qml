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

    // For what is made in a component, where `st: st` would mean itself.
    readonly property QtObject look: st
    readonly property QtObject letters: cues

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
        readonly property color codeColor: "white"
        readonly property int codePixelSize: 17
        readonly property string codeFamily: "monospace"
        readonly property int panePaddingX: 18
        readonly property int panePaddingY: 12
        readonly property int paneRadius: 14
        readonly property color paneTopColor: "grey"
        readonly property color paneBottomColor: "grey"
        readonly property color paneRimColor: "grey"
    }

    ByMyHeartPassage {
        id: passage

        width: 800
        st: st
        cues: cues
        steps: [{ text: "The kettle sings," }, { text: "and so do I." }]
    }

    // The drum makes the next passage in the background, a few lines at a time.
    Loader {
        id: later

        active: false
        asynchronous: true
        sourceComponent: ByMyHeartPassage {
            width: 800
            st: testCase.look
            cues: testCase.letters
            reading: true
            steps: Array.from({ length: 900 }, (_, at) => ({ text: "line " + at, kind: "code", start: at === 0, silent: true }))
        }
    }

    function test_a_long_block_made_in_the_background_has_its_pane() {
        later.active = true;
        tryCompare(later, "status", Loader.Ready, 20000);
        tryVerify(() => later.item.panes.length === 1 && later.item.panes[0].length === 900, 2000);
        later.active = false;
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
