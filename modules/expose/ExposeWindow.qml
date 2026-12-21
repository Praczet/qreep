import QtQuick
import QtQuick.Effects
import Quickshell.Wayland
import Quickshell.Widgets

// One window, where it is on its workspace.
Item {
    id: rootExposeWindow

    required property QtObject theme
    required property var client
    required property string iconSource
    required property real mapScale
    // Off the edge of the real screen; see ExposeMap.place.
    property bool outside: false
    property bool selected: false
    property bool matched: true

    readonly property QtObject et: theme.modules.expose
    readonly property real radius: Math.max(5, et.windowRounding * mapScale)
    readonly property int badgeSize: Math.round(Math.max(22, Math.min(52, height * 0.16)))

    signal hovered
    signal activated

    z: selected ? 2 : client.floating ? 1 : 0
    scale: selected ? et.selectedScale : 1
    opacity: matched ? 1 : et.unmatchedOpacity

    Behavior on scale {
        NumberAnimation {
            duration: rootExposeWindow.et.fadeDuration
            easing.type: Easing.OutCubic
        }
    }

    Behavior on opacity {
        NumberAnimation {
            duration: rootExposeWindow.et.fadeDuration
        }
    }

    RectangularShadow {
        anchors.fill: parent
        radius: rootExposeWindow.radius
        blur: rootExposeWindow.selected ? 34 : 14
        spread: rootExposeWindow.selected ? 3 : 0
        offset.y: rootExposeWindow.selected ? 0 : 4
        color: rootExposeWindow.selected ? Qt.alpha(rootExposeWindow.et.accentColor, 0.6) : rootExposeWindow.et.shadowColor
    }

    ClippingRectangle {
        anchors.fill: parent
        radius: rootExposeWindow.radius
        color: rootExposeWindow.et.windowColor

        // Only when there is nothing to show; otherwise the badge below names the app.
        Image {
            anchors.centerIn: parent
            visible: !preview.hasContent
            width: rootExposeWindow.badgeSize * 1.6
            height: width
            sourceSize: Qt.size(96, 96)
            source: rootExposeWindow.iconSource
            opacity: 0.6
        }

        ScreencopyView {
            id: preview

            // Tabs share their width, so show the left part instead of squeezing it.
            height: parent.height
            width: parent.width * Math.max(1, rootExposeWindow.client.tabs)
            captureSource: rootExposeWindow.client.previewSource
            // One frame is enough to recognise a window. The chosen one keeps moving.
            live: rootExposeWindow.selected
            paintCursor: false
        }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: rootExposeWindow.selected ? -border.width : 0
        radius: rootExposeWindow.radius + (rootExposeWindow.selected ? border.width : 0)
        color: "transparent"
        border.width: rootExposeWindow.selected ? rootExposeWindow.et.selectedBorderWidth : rootExposeWindow.outside ? 2 : 1
        border.color: rootExposeWindow.selected ? rootExposeWindow.et.accentColor : rootExposeWindow.outside ? rootExposeWindow.et.warningColor : rootExposeWindow.et.glassBorderColor
    }

    Image {
        anchors {
            horizontalCenter: parent.horizontalCenter
            verticalCenter: parent.bottom
            verticalCenterOffset: -height * 0.35
        }
        visible: preview.hasContent && parent.width > width * 1.5
        width: rootExposeWindow.badgeSize
        height: width
        sourceSize: Qt.size(96, 96)
        source: rootExposeWindow.iconSource
        smooth: true
        mipmap: true
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        // Not onEntered: the map opening under a resting pointer is not a choice.
        onPositionChanged: rootExposeWindow.hovered()
        onClicked: {
            rootExposeWindow.hovered();
            rootExposeWindow.activated();
        }
    }
}
