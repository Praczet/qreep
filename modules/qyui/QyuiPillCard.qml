import QtQuick

// One bar item in a slot column: a drag handle, and a dot that says whether it is on
// the bar. Filled is on, dim is on but waiting for its moment, a ring is hidden.
Item {
    id: rootQyuiPillCard

    required property QtObject tokens
    required property string pillId
    required property string label
    required property string icon
    property bool waiting: false
    property bool hideable: true
    property bool enabledPill: true
    property bool pinned: false
    property bool selected: false
    property bool dragged: false

    signal selectRequested
    signal enableToggled
    signal dragStarted(real sceneX, real sceneY)
    signal dragMoved(real sceneX, real sceneY)
    signal dragFinished

    height: tokens.cardHeight
    opacity: dragged ? 0.35 : 1

    // Sits under the controls, so a click on a switch stays a click on a switch.
    MouseArea {
        id: dragArea

        property real pressX: 0
        property real pressY: 0
        property bool dragging: false

        anchors.fill: parent
        preventStealing: true
        cursorShape: dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor

        onPressed: mouse => {
            pressX = mouse.x;
            pressY = mouse.y;
            dragging = false;
            rootQyuiPillCard.selectRequested();
        }
        onPositionChanged: mouse => {
            const scene = mapToItem(null, mouse.x, mouse.y);

            if (!dragging && Math.abs(mouse.x - pressX) + Math.abs(mouse.y - pressY) >= rootQyuiPillCard.tokens.dragThreshold) {
                dragging = true;
                rootQyuiPillCard.dragStarted(scene.x, scene.y);
            }

            if (dragging)
                rootQyuiPillCard.dragMoved(scene.x, scene.y);
        }
        onReleased: {
            if (dragging)
                rootQyuiPillCard.dragFinished();

            dragging = false;
        }
    }

    Text {
        id: iconText

        anchors {
            left: parent.left
            leftMargin: rootQyuiPillCard.tokens.cardPadding
            verticalCenter: parent.verticalCenter
        }
        width: rootQyuiPillCard.tokens.cardIconWidth
        text: rootQyuiPillCard.icon
        color: rootQyuiPillCard.enabledPill ? rootQyuiPillCard.tokens.accentColor : rootQyuiPillCard.tokens.faintTextColor
        font.family: rootQyuiPillCard.tokens.iconFontFamily
        font.pixelSize: rootQyuiPillCard.tokens.iconPixelSize
    }

    Text {
        anchors {
            left: iconText.right
            right: pin.left
            rightMargin: 8
            verticalCenter: parent.verticalCenter
        }
        text: rootQyuiPillCard.label
        color: !rootQyuiPillCard.enabledPill && !rootQyuiPillCard.selected ? rootQyuiPillCard.tokens.faintTextColor : (rootQyuiPillCard.waiting ? rootQyuiPillCard.tokens.secondaryTextColor : rootQyuiPillCard.tokens.primaryTextColor)
        font.pixelSize: rootQyuiPillCard.tokens.bodyPixelSize
        font.weight: rootQyuiPillCard.selected ? Font.DemiBold : Font.Normal
        elide: Text.ElideRight
    }

    Text {
        id: pin

        anchors {
            right: dotArea.left
            verticalCenter: parent.verticalCenter
        }
        visible: rootQyuiPillCard.pinned
        text: "󰤱"
        color: rootQyuiPillCard.tokens.secondaryTextColor
        font.family: rootQyuiPillCard.tokens.iconFontFamily
        font.pixelSize: rootQyuiPillCard.tokens.bodyPixelSize
    }

    // Bigger than the dot, so it can be hit.
    MouseArea {
        id: dotArea

        anchors.right: parent.right
        width: rootQyuiPillCard.tokens.cardPadding * 2 + rootQyuiPillCard.tokens.dotSize
        height: parent.height
        visible: rootQyuiPillCard.hideable
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            rootQyuiPillCard.selectRequested();
            rootQyuiPillCard.enableToggled();
        }

        Rectangle {
            anchors.centerIn: parent
            width: rootQyuiPillCard.tokens.dotSize
            height: width
            radius: width / 2
            scale: dotArea.containsMouse ? 1.4 : 1
            color: !rootQyuiPillCard.enabledPill ? "transparent" : (rootQyuiPillCard.waiting ? rootQyuiPillCard.tokens.faintTextColor : rootQyuiPillCard.tokens.accentColor)
            border.width: 1.5
            border.color: rootQyuiPillCard.enabledPill ? color : rootQyuiPillCard.tokens.faintTextColor

            Behavior on scale {
                NumberAnimation {
                    duration: rootQyuiPillCard.tokens.animationDuration
                    easing.type: Easing.OutBack
                }
            }

            Behavior on color {
                ColorAnimation {
                    duration: rootQyuiPillCard.tokens.animationDuration
                }
            }
        }
    }
}
