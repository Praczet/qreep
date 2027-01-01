import QtQuick

// A round icon that opens into its diagram: QyPictureView for diagrams. The glass is only the way
// there; the diagram lies straight on the page, which goes away. Give that a QySoften with
// `presence`, and `kept: 0`. It holds the keyboard while it is open, and
// gives it back. `st` needs what QyDiagramDesk and QyGlass need, errorColor and faintColor.
//
// No Quickshell in here, so qmltestrunner can load it: tests/tst_diagram_view.qml.
Item {
    id: rootQyDiagramView

    required property QtObject st
    property var diagram: null
    // The code beside it. The page remembers it.
    property bool coded: false
    property bool opened: false
    property real presence: opened ? 1 : 0
    // From the round icon (0) to the page (1).
    property real grown: opened ? 1 : 0
    readonly property bool showing: presence > 0 || grown > 0
    property Item before: null
    property rect from: Qt.rect(0, 0, 0, 0)
    // The glass is nearly gone, so the diagram begins.
    property bool begun: false
    readonly property Item desk: content.item ? content.item.desk : null

    signal codedPicked(bool coded)

    // `round` is the icon you came from.
    function open(what, round) {
        if (opened || !what)
            return;
        before = Window.activeFocusItem;
        from = mapFromItem(round, 0, 0, round.width, round.height);
        begun = false;
        diagram = what;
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

    // From the first moment: what is not visible cannot take the keyboard.
    visible: opened || showing
    onGrownChanged: {
        if (opened && grown > 0.8)
            begun = true;
        else if (!opened && grown === 0)
            begun = false;
    }

    Behavior on presence {
        NumberAnimation {
            duration: rootQyDiagramView.opened ? 420 : 360
            easing.type: Easing.OutCubic
        }
    }
    Behavior on grown {
        NumberAnimation {
            duration: rootQyDiagramView.opened ? 640 : 400
            easing.type: Easing.InOutCubic
        }
    }

    // Nothing below reacts while you look.
    Keys.onPressed: event => {
        event.accepted = true;
        if ([Qt.Key_Escape, Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space, Qt.Key_I].includes(event.key))
            close();
        else if (desk)
            desk.press(event);
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onWheel: wheel => wheel.accepted = true
    }

    QyGlass {
        id: frame

        function between(start, end) {
            return start + (end - start) * rootQyDiagramView.grown;
        }

        x: between(rootQyDiagramView.from.x, 0)
        y: between(rootQyDiagramView.from.y, 0)
        width: Math.max(1, between(rootQyDiagramView.from.width, rootQyDiagramView.width))
        height: Math.max(1, between(rootQyDiagramView.from.height, rootQyDiagramView.height))
        // Glass on glass is mud: the lanes are the only panes that stay.
        opacity: Math.min(1, (1 - rootQyDiagramView.grown) * 1.6)
        visible: rootQyDiagramView.grown > 0 && opacity > 0
        // Round for as long as it can.
        radius: Math.min(width / 2, height / 2, between(Math.min(width, height) / 2, 60))
        st: rootQyDiagramView.st
    }

    Loader {
        id: content

        anchors.fill: parent
        active: rootQyDiagramView.begun && rootQyDiagramView.diagram !== null
        opacity: rootQyDiagramView.opened ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: 160 }
        }

        sourceComponent: Item {
            readonly property Item desk: table

            QyDiagramDesk {
                id: table

                anchors.fill: parent
                st: rootQyDiagramView.st
                diagram: rootQyDiagramView.diagram
                covered: !rootQyDiagramView.opened
                coded: rootQyDiagramView.coded

                onDismissed: rootQyDiagramView.close()
                onCodedPicked: coded => rootQyDiagramView.codedPicked(coded)
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 34
                width: Math.min(implicitWidth, parent.width - 120)
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: rootQyDiagramView.diagram.title
                color: rootQyDiagramView.st.textColor
                font.pixelSize: 34
                font.weight: Font.ExtraLight
            }

            Text {
                readonly property string complaint: rootQyDiagramView.diagram.problems.join("\n")

                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 26
                width: Math.min(parent.width - 120, 1100)
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
                // Only until you walk.
                opacity: complaint || table.current < 0 ? 1 : 0
                text: complaint || "arrows walk  ·  c code  ·  f the whole  ·  esc back"
                color: complaint ? rootQyDiagramView.st.errorColor : rootQyDiagramView.st.faintColor
                font.pixelSize: 13
            }
        }
    }
}
