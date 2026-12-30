import QtQuick
import QtTest
import "../components"

// The small round picture opens into the whole one, and gives the keyboard back.
TestCase {
    id: testCase

    name: "QyPictureView"
    width: 900
    height: 600
    visible: true
    when: windowShown

    readonly property string cookie: Qt.resolvedUrl("../assets/icon_cookie.webp")
    readonly property string dragon: Qt.resolvedUrl("../assets/icon_dragon.webp")

    QtObject {
        id: st

        readonly property color textColor: "white"
        readonly property color dimColor: "grey"
        readonly property color accentColor: "green"
        readonly property color glassTopColor: "#20ffffff"
        readonly property color glassBottomColor: "#10ffffff"
        readonly property color glassRimColor: "#20ffffff"
    }

    FocusScope {
        id: page

        property int escapes: 0

        anchors.fill: parent
        Keys.onEscapePressed: escapes++

        QyPicture {
            id: small

            x: 40
            y: 50
            pictures: [{ alt: "one", url: testCase.cookie, path: "" }]
        }

        QyPictureView {
            id: view

            anchors.fill: parent
            st: st
        }
    }

    function init() {
        page.escapes = 0;
        page.forceActiveFocus();
    }

    function cleanup() {
        view.close();
        tryCompare(view, "showing", false);
    }

    function test_it_grows_from_the_small_one_to_all_of_it() {
        view.open(small.pictures, small.round);
        compare(view.from, Qt.rect(40, 50, small.size, small.size));
        tryCompare(view, "still", true);
        // Then the corners go.
        verify(view.squared < 1);
        tryCompare(view, "squared", 1);
        // Whole: the frame has the shape of the file, and stays on the page.
        fuzzyCompare(view.goalWidth / view.goalHeight, view.natural.width / view.natural.height, 0.01);
        verify(view.goalWidth <= 900 && view.goalHeight <= 600);
        keyClick(Qt.Key_Escape);
        verify(!view.opened);
        compare(page.escapes, 0);
        keyClick(Qt.Key_Escape);
        compare(page.escapes, 1);
    }

    function test_from_one_to_the_next_and_round() {
        view.open([{ alt: "one", url: testCase.cookie }, { alt: "gone", url: "", note: "There is no picture at /x" }, { alt: "two", url: testCase.dragon }], small.round);
        tryCompare(view, "still", true);
        keyClick(Qt.Key_Right);
        tryCompare(view, "index", 1);
        compare(view.note, "There is no picture at /x");
        tryCompare(view, "squared", 0);
        tryCompare(view, "swapping", false);
        keyClick(Qt.Key_Right);
        tryCompare(view, "index", 2);
        tryCompare(view, "swapping", false);
        keyClick(Qt.Key_Right);
        tryCompare(view, "index", 0);
        tryCompare(view, "swapping", false);
        compare(view.note, "");
    }

    function test_a_file_that_is_no_picture_says_so() {
        ignoreWarning(/tst_qy_picture_view/);
        view.open([{ alt: "", url: Qt.resolvedUrl("tst_qy_picture_view.qml"), path: "/x/y.png" }], small.round);
        tryCompare(view, "still", true);
        compare(view.note, "This picture could not be read: /x/y.png");
    }
}
