import QtQuick
import Quickshell.Widgets

// One monitor, drawn to its own proportions with the wallpaper on it. The parent
// decides the size and turns the drag signals into positions.
ClippingRectangle {
    id: rootDisplaysMonitorCard

    required property QtObject theme
    required property var monitor
    property bool selected: false
    property bool draggable: false
    property string wallpaperSource: ""
    // The first place is not a journey, and neither is the window finding its size.
    property bool settled: false
    readonly property QtObject t: theme.modules.displays

    signal clicked
    signal dragStarted
    signal dragMoved(real deltaX, real deltaY)
    signal dragFinished

    radius: t.cardRadius
    opacity: monitor.enabled ? 1 : t.offCardOpacity
    color: t.cardColor
    border.width: selected ? t.cardSelectedBorderWidth : t.cardBorderWidth
    border.color: selected ? t.accentColor : t.cardBorderColor
    z: mouse.dragging ? 1 : 0

    Behavior on x {
        enabled: rootDisplaysMonitorCard.settled

        SpringAnimation {
            spring: rootDisplaysMonitorCard.t.cardSpring
            damping: rootDisplaysMonitorCard.t.cardDamping
            epsilon: 0.25
        }
    }

    Behavior on y {
        enabled: rootDisplaysMonitorCard.settled

        SpringAnimation {
            spring: rootDisplaysMonitorCard.t.cardSpring
            damping: rootDisplaysMonitorCard.t.cardDamping
            epsilon: 0.25
        }
    }

    Behavior on width {
        enabled: rootDisplaysMonitorCard.settled

        SpringAnimation {
            spring: rootDisplaysMonitorCard.t.cardSpring
            damping: rootDisplaysMonitorCard.t.cardDamping
            epsilon: 0.25
        }
    }

    Behavior on height {
        enabled: rootDisplaysMonitorCard.settled

        SpringAnimation {
            spring: rootDisplaysMonitorCard.t.cardSpring
            damping: rootDisplaysMonitorCard.t.cardDamping
            epsilon: 0.25
        }
    }

    Timer {
        interval: rootDisplaysMonitorCard.t.settleDelay
        running: true
        onTriggered: rootDisplaysMonitorCard.settled = true
    }

    Image {
        anchors.fill: parent
        visible: rootDisplaysMonitorCard.monitor.enabled
        source: rootDisplaysMonitorCard.wallpaperSource
        cache: false
        asynchronous: true
        sourceSize.width: 960
        fillMode: Image.PreserveAspectCrop
    }

    Rectangle {
        anchors.fill: parent
        color: mouse.containsMouse ? rootDisplaysMonitorCard.t.cardHoverShadeColor : rootDisplaysMonitorCard.t.cardShadeColor

        Behavior on color {
            ColorAnimation {
                duration: 160
            }
        }
    }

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
            text: rootDisplaysMonitorCard.monitor.name + " · " + rootDisplaysMonitorCard.monitor.pixelWidth + " × " + rootDisplaysMonitorCard.monitor.pixelHeight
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
