import QtQuick

// The line you type in, as in nvim: "/" and a search, ":" and a number. A search stays, quieter,
// while you walk the hits.
Rectangle {
    id: rootByMyMindFinder

    required property QtObject st
    property bool shown: false
    property bool typing: false
    property string sign: "/"
    // What stands at its end, in the place of how many hits there are.
    property var told: null
    property int hit: 0
    property int count: 0
    readonly property alias words: input.text
    property alias validator: input.validator

    signal edited(string words)
    signal stepped(int step)
    signal accepted
    signal cancelled

    width: 420
    height: 44
    radius: height / 2
    color: st.finderColor
    border.width: 1
    border.color: typing ? Qt.alpha(st.accentColor, 0.55) : st.paneRimColor
    opacity: shown ? 1 : 0
    visible: opacity > 0.01

    Behavior on opacity {
        NumberAnimation { duration: 200 }
    }
    Behavior on border.color {
        ColorAnimation { duration: 200 }
    }

    Text {
        id: slash

        x: 20
        anchors.verticalCenter: parent.verticalCenter
        text: rootByMyMindFinder.sign
        color: rootByMyMindFinder.st.accentColor
        font.pixelSize: 18
    }

    TextInput {
        id: input

        anchors.left: slash.right
        anchors.right: place.left
        anchors.leftMargin: 10
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        enabled: rootByMyMindFinder.typing
        clip: true
        color: rootByMyMindFinder.st.textColor
        selectionColor: Qt.alpha(rootByMyMindFinder.st.accentColor, 0.35)
        selectedTextColor: color
        font.pixelSize: 17

        onTextEdited: rootByMyMindFinder.edited(text)

        Keys.onPressed: event => {
            event.accepted = true;
            if (event.key === Qt.Key_Escape)
                rootByMyMindFinder.cancelled();
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                rootByMyMindFinder.accepted();
            else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab)
                rootByMyMindFinder.stepped(1);
            else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab)
                rootByMyMindFinder.stepped(-1);
            else
                event.accepted = false;
        }
    }

    Text {
        id: place

        anchors.right: parent.right
        anchors.rightMargin: 20
        anchors.verticalCenter: parent.verticalCenter
        text: rootByMyMindFinder.told !== null ? rootByMyMindFinder.told : input.text.trim().length === 0 ? "" : rootByMyMindFinder.count === 0 ? "not here" : (rootByMyMindFinder.hit + 1) + " of " + rootByMyMindFinder.count + (rootByMyMindFinder.typing ? "" : "  ·  n  N")
        color: rootByMyMindFinder.st.dimColor
        font.pixelSize: 13
    }

    function start() {
        input.text = "";
        input.forceActiveFocus();
    }
}
