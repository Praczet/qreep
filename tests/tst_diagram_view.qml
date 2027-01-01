import QtQuick
import QtTest
import "../components"

// The round icon opens into its diagram, lets you walk in it, and gives the keyboard back.
TestCase {
    id: testCase

    name: "QyDiagramView"
    width: 1000
    height: 700
    visible: true
    when: windowShown

    readonly property var tea: ({
        title: "Tea", code: "Boil -> Pour", lanes: [], problems: [],
        nodes: ["Boil", "Pour"].map((text, at) => ({ key: text, text: text, shape: "step", time: "", colour: "", bare: false, strong: false, lane: -1, line: 0, along: at, col: at, row: 0, span: 1 })),
        edges: [{ from: 0, to: 1, say: "", while: false }]
    })

    QtObject {
        id: st

        readonly property color textColor: "white"
        readonly property color dimColor: "grey"
        readonly property color faintColor: "grey"
        readonly property color errorColor: "red"
        readonly property color accentColor: "green"
        readonly property color boxColor: "black"
        readonly property color markTextColor: "black"
        readonly property color glassTopColor: "#20ffffff"
        readonly property color glassBottomColor: "#10ffffff"
        readonly property color glassRimColor: "#20ffffff"
        readonly property int glideDuration: 50
        readonly property color paneColor: "#20ffffff"
        readonly property color paneRimColor: "#20ffffff"
        readonly property string codeFamily: "monospace"
        readonly property int codePixelSize: 13
        readonly property QyHues hues: QyHues {
            accentColor: st.accentColor
        }
    }

    FocusScope {
        id: page

        property int escapes: 0

        anchors.fill: parent
        Keys.onEscapePressed: escapes++

        QyPicture {
            id: icon

            x: 40
            y: 50
            glyph: "x"
        }

        QyDiagramView {
            id: view

            anchors.fill: parent
            st: st
            onCodedPicked: on => coded = on
        }
    }

    function init() {
        page.escapes = 0;
        page.forceActiveFocus();
        verify(icon.visible);
        view.open(testCase.tea, icon.round);
        compare(view.from, Qt.rect(40, 50, icon.size, icon.size));
        tryCompare(view, "grown", 1);
        verify(view.desk !== null);
    }

    function cleanup() {
        view.close();
        tryCompare(view, "showing", false);
        compare(view.desk, null);
    }

    function test_the_keys_stay_inside() {
        keyClick(Qt.Key_Right);
        compare(view.desk.stage.current, 0);
        keyClick(Qt.Key_Right);
        compare(view.desk.stage.current, 1);
        keyClick(Qt.Key_F);
        compare(view.desk.stage.current, -1);
        keyClick(Qt.Key_Escape);
        verify(!view.opened);
        compare(page.escapes, 0);
        keyClick(Qt.Key_Escape);
        compare(page.escapes, 1);
    }

    function test_the_code_beside_it() {
        keyClick(Qt.Key_C);
        verify(view.coded);
        verify(view.desk.paneRoom > 100);
        compare(view.desk.stage.x, view.desk.paneRoom);
        keyClick(Qt.Key_Right);
        compare(view.desk.stage.current, 0);
        keyClick(Qt.Key_C);
        compare(view.desk.stage.x, 0);
        verify(view.opened);
    }

    function test_the_mouse() {
        const stage = view.desk.stage;

        wait(150);
        // On the first box: you are there.
        const box = stage.place(0);
        mouseClick(stage, box.x, box.y);
        compare(stage.current, 0);
        // Beside everything: the whole of it, and only then the way out.
        mouseClick(view, 500, 640);
        compare(stage.current, -1);
        verify(view.opened);
        const eye = stage.eyeX;
        mouseDrag(view, 500, 560, 120, 0);
        verify(stage.eyeX < eye - 20);
        verify(view.opened);
        mouseClick(view, 500, 640);
        verify(!view.opened);
    }
}
