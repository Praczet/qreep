import QtQuick

// One monitor, drawn to its own proportions. The parent decides the size and
// turns the drag signals into positions.
Rectangle {
    id: rootDisplaysMonitorCard

    required property QtObject theme
    required property var monitor
    property bool selected: false
    property bool draggable: false
    readonly property QtObject t: theme.modules.displays

    signal clicked
    signal dragStarted
    signal dragMoved(real deltaX, real deltaY)
    signal dragFinished

    radius: t.cardRadius
    opacity: monitor.enabled ? 1 : t.offCardOpacity
    color: selected ? t.cardSelectedColor : (mouse.containsMouse ? t.cardHoverColor : t.cardColor)
    border.width: selected ? t.cardSelectedBorderWidth : t.cardBorderWidth
    border.color: selected ? t.accentColor : t.borderColor
    z: mouse.dragging ? 1 : 0
    clip: true

    Column {
        anchors.centerIn: parent
        width: parent.width - rootDisplaysMonitorCard.t.cardPadding * 2
        spacing: 2

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: rootDisplaysMonitorCard.monitor.label
            color: rootDisplaysMonitorCard.t.primaryTextColor
            font.pixelSize: rootDisplaysMonitorCard.t.cardTitlePixelSize
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: rootDisplaysMonitorCard.monitor.name + " · " + rootDisplaysMonitorCard.monitor.pixelWidth + "×" + rootDisplaysMonitorCard.monitor.pixelHeight
            color: rootDisplaysMonitorCard.t.secondaryTextColor
            font.pixelSize: rootDisplaysMonitorCard.t.smallPixelSize
            elide: Text.ElideRight
        }
    }

    MouseArea {
        id: mouse

        property point pressPoint: Qt.point(0, 0)
        property bool dragging: false

        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: rootDisplaysMonitorCard.draggable ? (dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor) : Qt.PointingHandCursor

        onPressed: event => {
            pressPoint = mapToItem(rootDisplaysMonitorCard.parent, event.x, event.y);
            dragging = false;
        }

        onPositionChanged: event => {
            if (!pressed || !rootDisplaysMonitorCard.draggable)
                return;

            // Measured in the parent: the card itself moves under the pointer.
            const point = mapToItem(rootDisplaysMonitorCard.parent, event.x, event.y);
            const deltaX = point.x - pressPoint.x;
            const deltaY = point.y - pressPoint.y;

            if (!dragging && Math.hypot(deltaX, deltaY) >= rootDisplaysMonitorCard.t.dragThreshold) {
                dragging = true;
                rootDisplaysMonitorCard.dragStarted();
            }

            if (dragging)
                rootDisplaysMonitorCard.dragMoved(deltaX, deltaY);
        }

        onReleased: {
            if (dragging) {
                dragging = false;
                rootDisplaysMonitorCard.dragFinished();
            } else {
                rootDisplaysMonitorCard.clicked();
            }
        }
    }
}
