import QtQuick
import QtTest
import "../components"

// The help holds the keyboard while it is open, and gives it back.
TestCase {
    id: testCase

    name: "QyHelp"
    width: 900
    height: 600
    visible: true
    when: windowShown

    QtObject {
        id: st

        readonly property color textColor: "white"
        readonly property color dimColor: "grey"
        readonly property color faintColor: "grey"
        readonly property color accentColor: "green"
        readonly property color glassTopColor: "#20ffffff"
        readonly property color glassBottomColor: "#10ffffff"
        readonly property color glassRimColor: "#20ffffff"
    }

    TextInput {
        id: field

        width: 100
        height: 20
    }

    QyHelp {
        id: help

        anchors.fill: parent
        st: st
        title: "Keys"
        columns: [[{ title: "One", rows: [[["a", "b"], "does it"]] }]]
    }

    // A page that is a FocusScope with the help inside it, as bymyheart is.
    FocusScope {
        id: page

        property int escapes: 0

        anchors.fill: parent
        Keys.onEscapePressed: escapes++

        QyHelp {
            id: inner

            anchors.fill: parent
            st: st
        }
    }

    // Giving the keyboard to a scope gives it to the child that had it last: the closed help.
    function test_a_scope_gets_its_keys_back() {
        page.forceActiveFocus();
        inner.open();
        verify(inner.activeFocus);
        keyClick(Qt.Key_Escape);
        verify(!inner.opened);
        compare(page.escapes, 0);
        keyClick(Qt.Key_Escape);
        compare(page.escapes, 1);
        tryCompare(inner, "showing", false);
        keyClick(Qt.Key_Escape);
        compare(page.escapes, 2);
    }

    function test_keyboard_comes_back_data() {
        return [{ tag: "f1", key: Qt.Key_F1 }, { tag: "escape", key: Qt.Key_Escape }];
    }

    function test_keyboard_comes_back(data) {
        field.forceActiveFocus();
        help.open();
        verify(help.activeFocus);
        keyClick(Qt.Key_X);
        compare(field.text, "");
        verify(help.opened);
        keyClick(data.key);
        verify(!help.opened);
        verify(field.activeFocus);
        tryCompare(help, "showing", false);
    }

    function test_a_click_closes_it() {
        help.open();
        mouseClick(help, 450, 300);
        verify(!help.opened);
    }
}
