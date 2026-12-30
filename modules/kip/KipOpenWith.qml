import QtQuick
import QtQuick.Effects

// Ctrl+O on a page that shows a Markdown file: KIP's "Open with" list on a pane of glass, over
// that page. Used by bymyheart and bymymind; the page runs what was picked. Like QyHelp it
// makes the page soft (`layer.enabled: showing`, `layer.effect: soften`), holds the keyboard
// while it is open, and gives it back.
//
// No Quickshell in here, so qmltestrunner can load it: tests/tst_kip_open_with.qml.
Item {
    id: rootKipOpenWith

    // KipTheme: the openers, and the clothes of the chooser.
    required property QtObject kipTheme
    required property string iconFontFamily
    // The file, absolute. Nothing opens without one.
    property string path: ""
    // The page you are on, by its opener id: it is not offered.
    property string here: ""
    property bool opened: false
    property real presence: opened ? 1 : 0
    readonly property bool showing: presence > 0
    property Item before: null

    // KIP comes from a line in the file; these pages do not, so they promise none.
    readonly property var plainHints: ({ default: "in nvim", vivify: "rendered in the browser" })
    readonly property bool inLogseq: path.startsWith(kipTheme.logseqGraphDir + "/")
    readonly property var options: kipTheme.markdownOpeners.filter(opener => opener.id !== here && (!opener.logseqOnly || inLogseq)).map(opener => plainHints[opener.id] ? Object.assign({}, opener, { hint: plainHints[opener.id] }) : opener)

    signal picked(var option)

    readonly property Component soften: Component {
        MultiEffect {
            blurEnabled: true
            blurMax: 40
            blur: rootKipOpenWith.presence
            opacity: 1 - rootKipOpenWith.presence * 0.5
        }
    }

    function open() {
        if (opened || path.length === 0)
            return;
        before = Window.activeFocusItem;
        chooser.selectedIndex = 0;
        opened = true;
        forceActiveFocus();
    }

    function close() {
        if (!opened)
            return;
        opened = false;
        // Let go first: a FocusScope around this would hand the keyboard straight back to it.
        focus = false;
        if (before)
            before.forceActiveFocus();
        before = null;
    }

    function pick(index) {
        const option = options[index];

        if (!opened || !option)
            return;
        close();
        picked(option);
    }

    function move(step) {
        chooser.selectedIndex = (chooser.selectedIndex + step + options.length) % options.length;
    }

    // From the first moment: what is not visible cannot take the keyboard.
    visible: opened || showing

    Behavior on presence {
        NumberAnimation {
            duration: rootKipOpenWith.opened ? 260 : 180
            easing.type: Easing.OutCubic
        }
    }

    // Nothing below reacts while you choose.
    Keys.onPressed: event => {
        event.accepted = true;
        if (event.key === Qt.Key_Escape || event.key === Qt.Key_O && event.modifiers & Qt.ControlModifier)
            close();
        else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab)
            move(1);
        else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab)
            move(-1);
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
            pick(chooser.selectedIndex);
        else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_9)
            pick(event.key - Qt.Key_1);
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        onClicked: rootKipOpenWith.close()
        onWheel: wheel => wheel.accepted = true
    }

    // Not on the chooser itself: that one animates its own opacity when it pops up.
    Item {
        anchors.centerIn: parent
        width: Math.min(rootKipOpenWith.kipTheme.chooserOverlayMaxWidth, parent.width - 40)
        height: chooser.height
        opacity: rootKipOpenWith.presence

        // A click between the rows is not a click beside the pane.
        MouseArea {
            anchors.fill: parent
        }

        KipChooser {
            id: chooser

            width: parent.width
            kipTheme: rootKipOpenWith.kipTheme
            iconFontFamily: rootKipOpenWith.iconFontFamily
            title: "Open " + rootKipOpenWith.path.replace(/^.*\//, "") + " with"
            options: rootKipOpenWith.options
            onPicked: index => rootKipOpenWith.pick(index)
        }
    }
}
