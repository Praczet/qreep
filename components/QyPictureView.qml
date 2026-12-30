import QtQuick
import QtQuick.Effects

// A small round picture (QyPicture) that opens into the whole one, over a page that goes
// soft: give the page a QySoften with `presence`. It holds the keyboard while it is open, and
// gives it back. `st` needs the glass colours of QyGlass, textColor, dimColor and accentColor.
//
// No Quickshell in here, so qmltestrunner can load it: tests/tst_qy_picture_view.qml.
Item {
    id: rootQyPictureView

    required property QtObject st
    property var pictures: []
    property int index: 0
    property bool opened: false
    property real presence: opened ? 1 : 0
    // From the small round one (0) to the whole picture (1). It waits for the file.
    property real grown: opened && settled ? 1 : 0
    readonly property bool showing: presence > 0 || grown > 0
    property Item before: null

    readonly property var picture: pictures[index] || null
    // Why there is nothing to see, or "".
    readonly property string note: !picture ? "" : picture.url.length === 0 ? picture.note || "" : photo.status === Image.Error ? "This picture could not be read: " + (picture.path || picture.url) : ""
    readonly property bool ready: note.length > 0 || photo.status === Image.Ready
    property bool settled: false
    property bool swapping: false

    property rect from: Qt.rect(0, 0, 0, 0)
    // The size of the file, once it is known. Something small is not blown up to mush.
    property size natural: Qt.size(16, 9)
    readonly property real fit: Math.min((width - 120) / natural.width, (height - 200) / natural.height, 2)
    readonly property bool still: grown === 1
    // The second step: once it has arrived, the round corners go, and you see all of it.
    property real squared: opened && still && note.length === 0 ? 1 : 0
    property real goalWidth: Math.max(1, note.length > 0 ? Math.min(560, width - 80) : natural.width * fit)
    property real goalHeight: Math.max(1, note.length > 0 ? 220 : natural.height * fit)

    // `round` is the QyPicture you came from.
    function open(list, round) {
        if (opened || list.length === 0)
            return;
        before = Window.activeFocusItem;
        settled = false;
        swapping = false;
        from = mapFromItem(round, 0, 0, round.width, round.height);
        index = 0;
        pictures = list;
        opened = true;
        forceActiveFocus();
        settle();
    }

    function close() {
        if (!opened)
            return;
        swap.stop();
        swapping = false;
        opened = false;
        // Let go first: a FocusScope around this would hand the keyboard straight back to it.
        focus = false;
        if (before)
            before.forceActiveFocus();
        before = null;
    }

    function step(way) {
        if (!opened || pictures.length < 2 || swap.running)
            return;
        swapping = true;
        swap.way = way;
        swap.restart();
    }

    // The file is there, or it never will be.
    function settle() {
        if (!opened || !ready || swap.running)
            return;
        if (photo.status === Image.Ready)
            natural = Qt.size(photo.implicitWidth, photo.implicitHeight);
        settled = true;
        swapping = false;
    }

    onReadyChanged: settle()

    Timer {
        id: swap

        property int way: 1

        interval: 170
        onTriggered: {
            const view = rootQyPictureView;

            view.index = (view.index + way + view.pictures.length) % view.pictures.length;
            Qt.callLater(view.settle);
        }
    }

    // From the first moment: what is not visible cannot take the keyboard.
    visible: opened || showing

    Behavior on presence {
        NumberAnimation {
            duration: rootQyPictureView.opened ? 420 : 360
            easing.type: Easing.OutCubic
        }
    }
    Behavior on grown {
        NumberAnimation {
            duration: rootQyPictureView.opened ? 640 : 400
            easing.type: Easing.InOutCubic
        }
    }
    Behavior on squared {
        NumberAnimation {
            duration: rootQyPictureView.opened ? 380 : 200
            easing.type: Easing.InOutCubic
        }
    }
    // Only from one picture to the next.
    Behavior on goalWidth {
        enabled: rootQyPictureView.still && rootQyPictureView.opened
        NumberAnimation { duration: 380; easing.type: Easing.InOutCubic }
    }
    Behavior on goalHeight {
        enabled: rootQyPictureView.still && rootQyPictureView.opened
        NumberAnimation { duration: 380; easing.type: Easing.InOutCubic }
    }

    // Nothing below reacts while you look.
    Keys.onPressed: event => {
        event.accepted = true;
        if ([Qt.Key_Escape, Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space, Qt.Key_I].includes(event.key))
            close();
        else if (event.key === Qt.Key_Right || event.key === Qt.Key_L)
            step(1);
        else if (event.key === Qt.Key_Left || event.key === Qt.Key_H)
            step(-1);
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        onClicked: rootQyPictureView.close()
        onWheel: wheel => wheel.accepted = true
    }

    Item {
        id: frame

        readonly property real grown: rootQyPictureView.grown

        function between(start, end) {
            return start + (end - start) * grown;
        }

        x: between(rootQyPictureView.from.x, (rootQyPictureView.width - rootQyPictureView.goalWidth) / 2)
        y: between(rootQyPictureView.from.y, (rootQyPictureView.height - rootQyPictureView.goalHeight) / 2 - 20)
        width: Math.max(1, between(rootQyPictureView.from.width, rootQyPictureView.goalWidth))
        height: Math.max(1, between(rootQyPictureView.from.height, rootQyPictureView.goalHeight))
        visible: grown > 0

        // Round for as long as it can.
        readonly property real radius: Math.min(width / 2, height / 2, between(Math.min(width, height) / 2, 52)) * (1 - rootQyPictureView.squared)
    }

    // Always a layer: MultiEffect does not notice one that comes later. One pixel until needed.
    // As big as the page, so nothing is made anew with every step of the way. The picture
    // fills its frame: round, that is its middle, and at the end it is all of it.
    Item {
        id: paper

        width: rootQyPictureView.showing ? parent.width : 1
        height: rootQyPictureView.showing ? parent.height : 1
        visible: false
        layer.enabled: true

        Image {
            id: photo

            x: frame.x
            y: frame.y
            width: frame.width
            height: frame.height
            source: rootQyPictureView.showing && rootQyPictureView.picture ? rootQyPictureView.picture.url : ""
            sourceSize.width: rootQyPictureView.width
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            smooth: true
            mipmap: true
        }
    }

    Item {
        id: shape

        width: rootQyPictureView.showing ? parent.width : 1
        height: rootQyPictureView.showing ? parent.height : 1
        visible: false
        layer.enabled: true

        Rectangle {
            x: frame.x
            y: frame.y
            width: frame.width
            height: frame.height
            radius: frame.radius
        }
    }

    QyGlass {
        anchors.fill: frame
        visible: frame.visible
        radius: frame.radius
        st: rootQyPictureView.st

        Text {
            anchors.centerIn: parent
            width: parent.width - 80
            visible: rootQyPictureView.still && rootQyPictureView.note.length > 0
            text: rootQyPictureView.note
            textFormat: Text.PlainText
            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
            horizontalAlignment: Text.AlignHCenter
            color: rootQyPictureView.st.dimColor
            font.pixelSize: 16
        }
    }

    MultiEffect {
        anchors.fill: parent
        visible: frame.visible && rootQyPictureView.note.length === 0
        source: paper
        autoPaddingEnabled: false
        maskEnabled: true
        maskSource: shape
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
        opacity: rootQyPictureView.swapping ? 0 : 1

        Behavior on opacity {
            NumberAnimation { duration: 160 }
        }
    }

    Rectangle {
        anchors.fill: frame
        visible: frame.visible
        radius: frame.radius
        color: "transparent"
        border.width: 1
        border.color: rootQyPictureView.st.glassRimColor
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: frame.y + frame.height + 18
        width: Math.min(parent.width - 120, 900)
        spacing: 12
        opacity: Math.max(0, Math.min(1, rootQyPictureView.grown * 2 - 1))

        Text {
            width: parent.width
            visible: text.length > 0
            text: rootQyPictureView.picture ? rootQyPictureView.picture.alt : ""
            textFormat: Text.PlainText
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            color: rootQyPictureView.st.textColor
            font.pixelSize: 17
            font.weight: Font.Light
        }

        // One dot for each, and the one you are at.
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: rootQyPictureView.pictures.length > 1
            spacing: 9

            Repeater {
                model: rootQyPictureView.pictures.length

                Rectangle {
                    required property int index
                    readonly property bool here: index === rootQyPictureView.index

                    width: 8
                    height: 8
                    radius: 4
                    color: here ? rootQyPictureView.st.accentColor : rootQyPictureView.st.dimColor
                    opacity: here ? 1 : 0.5
                }
            }
        }
    }
}
