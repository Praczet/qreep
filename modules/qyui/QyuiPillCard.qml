import QtQuick
import "../../components" as Components

// One bar item in a slot column: a drag handle that also has its switches.
Rectangle {
    id: rootQyuiPillCard

    required property QtObject tokens
    required property string pillId
    required property string label
    required property string icon
    property string status: ""
    property bool hideable: true
    property bool enabledPill: true
    property bool pinned: false
    property bool selected: false
    property bool dragged: false

    signal selectRequested
    signal enableToggled
    signal pinToggled
    signal dragStarted(real sceneX, real sceneY)
    signal dragMoved(real sceneX, real sceneY)
    signal dragFinished

    height: tokens.cardHeight
    radius: tokens.cardRadius
    opacity: dragged ? 0.35 : (enabledPill ? 1 : 0.6)
    color: selected ? tokens.selectedColor : tokens.cardColor
    border.width: 1
    border.color: selected ? tokens.accentColor : tokens.borderColor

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
        color: rootQyuiPillCard.tokens.accentColor
        font.family: rootQyuiPillCard.tokens.iconFontFamily
        font.pixelSize: rootQyuiPillCard.tokens.iconPixelSize
    }

    Column {
        anchors {
            left: iconText.right
            right: controls.left
            rightMargin: 8
            verticalCenter: parent.verticalCenter
        }

        Text {
            width: parent.width
            text: rootQyuiPillCard.label
            color: rootQyuiPillCard.tokens.primaryTextColor
            font.pixelSize: rootQyuiPillCard.tokens.bodyPixelSize
            elide: Text.ElideRight
        }

        Text {
            width: parent.width
            visible: text.length > 0
            text: rootQyuiPillCard.status
            color: rootQyuiPillCard.tokens.secondaryTextColor
            font.pixelSize: rootQyuiPillCard.tokens.metaPixelSize
            elide: Text.ElideRight
        }
    }

    Row {
        id: controls

        anchors {
            right: parent.right
            rightMargin: rootQyuiPillCard.tokens.cardPadding
            verticalCenter: parent.verticalCenter
        }
        spacing: 8

        Components.QyButton {
            visible: rootQyuiPillCard.hideable
            anchors.verticalCenter: parent.verticalCenter
            tokens: rootQyuiPillCard.tokens
            icon: "󰤱"
            checked: rootQyuiPillCard.pinned
            onClicked: rootQyuiPillCard.pinToggled()
        }

        Components.QySwitch {
            visible: rootQyuiPillCard.hideable
            anchors.verticalCenter: parent.verticalCenter
            tokens: rootQyuiPillCard.tokens
            checked: rootQyuiPillCard.enabledPill
            onToggled: rootQyuiPillCard.enableToggled()
        }
    }
}
