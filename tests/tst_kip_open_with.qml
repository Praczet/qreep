import QtQuick
import QtTest
import "../modules/kip"

// Ctrl+O on a page that shows a Markdown file.
TestCase {
    id: testCase

    name: "KipOpenWith"
    width: 900
    height: 600
    visible: true
    when: windowShown

    // As much of KipTheme as the chooser wears.
    QtObject {
        id: kipTheme

        readonly property string logseqGraphDir: "/notes"
        readonly property var markdownOpeners: [
            { id: "logseq", label: "Logseq", hint: "", icon: "", logseqOnly: true },
            { id: "default", label: "Default", hint: "", icon: "" },
            { id: "bymyheart", label: "By my heart", hint: "", icon: "" },
            { id: "bymymind", label: "By my mind", hint: "", icon: "" }
        ]
        readonly property bool reducedMotion: true
        readonly property int chooserOverlayMaxWidth: 520
        readonly property int chooserPreviewWidth: 180
        readonly property int chooserRadius: 22
        readonly property int rowRadius: 7
        readonly property int commandRowHeight: 38
        readonly property int bodyPixelSize: 13
        readonly property int metaPixelSize: 10
        readonly property int iconPixelSize: 18
        readonly property int appMoveDuration: 0
        readonly property int appFadeDuration: 0
        readonly property real appGlideSpring: 4
        readonly property real appGlideDamping: 0.3
        readonly property real listSelectedShift: 4
        readonly property color primaryTextColor: "white"
        readonly property color secondaryTextColor: "grey"
        readonly property color accentColor: "green"
        readonly property color tertiaryAccentColor: "green"
        readonly property color focusBorderColor: "green"
        readonly property color selectedRowColor: "black"
        readonly property color hoveredRowColor: "black"
        readonly property color inputColor: "black"
        readonly property color glassTopColor: "black"
        readonly property color glassBottomColor: "black"
        readonly property color glassRimColor: "black"
        readonly property color glassSmokeColor: "black"
    }

    FocusScope {
        id: page

        property int escapes: 0

        anchors.fill: parent
        Keys.onEscapePressed: escapes++

        KipOpenWith {
            id: openWith

            anchors.fill: parent
            kipTheme: kipTheme
            iconFontFamily: "monospace"
            here: "bymymind"
        }
    }

    SignalSpy {
        id: picks

        target: openWith
        signalName: "picked"
    }

    function init() {
        openWith.path = "/code/a.md";
        openWith.first = [];
        openWith.last = [];
        page.escapes = 0;
        picks.clear();
        page.forceActiveFocus();
    }

    function ids() {
        return openWith.options.map(option => option.id);
    }

    function test_the_list_leaves_out_this_page_and_logseq_outside_the_graph() {
        compare(ids(), ["default", "bymyheart"]);
        openWith.path = "/notes/pages/a.md";
        compare(ids(), ["logseq", "default", "bymyheart"]);
        openWith.path = "/notes-old/a.md";
        compare(ids(), ["default", "bymyheart"]);
    }

    function test_what_is_not_about_the_file_comes_last() {
        const before = openWith.options.length;

        openWith.last = [{ id: "task", label: "Only the task", hint: "", icon: "" }];
        compare(openWith.options.length, before + 1);
        compare(openWith.options[before].id, "task");
    }

    function test_what_only_the_page_can_do_comes_first() {
        openWith.first = [{ id: "platen", label: "Platen", hint: "", icon: "" }];
        compare(ids(), ["platen", "default", "bymyheart"]);
        openWith.open();
        keyClick(Qt.Key_Return);
        compare(picks.signalArguments[0][0].id, "platen");
    }

    function test_choosing_with_the_keyboard() {
        openWith.open();
        keyClick(Qt.Key_Down);
        keyClick(Qt.Key_Return);
        compare(picks.count, 1);
        compare(picks.signalArguments[0][0].id, "bymyheart");
        verify(!openWith.opened);

        openWith.open();
        keyClick(Qt.Key_9);
        verify(openWith.opened);
        keyClick(Qt.Key_1);
        compare(picks.signalArguments[1][0].id, "default");
    }

    function test_escape_and_ctrl_o_give_the_keyboard_back() {
        openWith.open();
        keyClick(Qt.Key_Escape);
        verify(!openWith.opened);
        compare(page.escapes, 0);
        keyClick(Qt.Key_Escape);
        compare(page.escapes, 1);

        openWith.open();
        keyClick(Qt.Key_O, Qt.ControlModifier);
        verify(!openWith.opened);
        keyClick(Qt.Key_Escape);
        compare(page.escapes, 2);
        compare(picks.count, 0);
    }

    function test_no_file_no_list() {
        openWith.path = "";
        openWith.open();
        verify(!openWith.opened);
    }
}
