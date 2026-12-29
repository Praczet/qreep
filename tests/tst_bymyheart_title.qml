import QtQuick
import QtTest
import "../modules/bymyheart"

TestCase {
    id: root

    name: "ByMyHeartTitle"
    visible: true
    when: windowShown
    width: 600
    height: 200

    QtObject {
        id: look

        readonly property int titlePixelSize: 34
        readonly property color textColor: "white"
        readonly property color accentColor: "green"
    }

    ByMyHeartCues {
        id: letters
    }

    ByMyHeartTitle {
        id: title

        width: 600
        st: look
        cues: letters
    }

    SignalSpy {
        id: clicks

        target: title
        signalName: "wordClicked"
    }

    function test_every_word_can_be_clicked() {
        title.title = "Ode - to Turtles";
        waitForRendering(title);
        clicks.clear();
        const row = title.children[0].children;
        const shown = Array.from(row).filter(item => item.text !== undefined);

        compare(shown.map(item => item.text), ["Ode", "-", "to", "Turtles"]);
        shown.forEach(item => mouseClick(item));
        // The dash is not a word, and does not count as one.
        compare(clicks.signalArguments.map(call => call[0].place), [0, 1, 2]);
        compare(clicks.signalArguments[2][1], shown[3]);
    }

    function test_a_long_title_gets_smaller() {
        title.title = "Short";
        compare(title.pixelSize, 34);
        title.title = "A Rather Long Title About a Kettle and Its Lid";
        verify(title.pixelSize < 34 && title.pixelSize >= 18);
    }
}
