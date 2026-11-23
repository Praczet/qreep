import QtQuick

// A whole number on a track. Like the stepper, it only reports: `moved` while
// dragging (show it, do not save it), `committed` on release, click, wheel or
// arrow key (save that one). The owner sets `value` back.
Item {
    id: rootQySlider

    required property QtObject tokens
    property int value: 0
    property int minimum: 0
    property int maximum: 100
    property int step: 5

    // What the slider shows: the drag position while dragging, `value` otherwise.
    readonly property int shownValue: dragArea.pressed ? dragValue : value
    property int dragValue: value

    signal moved(int value)
    signal committed(int value)

    implicitWidth: tokens.settingControlWidth
    implicitHeight: tokens.sliderHandleSize
    opacity: enabled ? 1 : 0.4
    activeFocusOnTab: true

    function clamp(number) {
        return Math.max(minimum, Math.min(maximum, Math.round(number)));
    }

    function valueAt(x) {
        const usable = Math.max(1, width - handle.width);
        return clamp(minimum + (x - handle.width / 2) / usable * (maximum - minimum));
    }

    readonly property real fraction: maximum > minimum ? (shownValue - minimum) / (maximum - minimum) : 0

    Keys.onLeftPressed: committed(clamp(value - step))
    Keys.onRightPressed: committed(clamp(value + step))

    Rectangle {
        id: track

        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: rootQySlider.tokens.sliderTrackHeight
        radius: height / 2
        color: rootQySlider.tokens.controlColor

        Rectangle {
            width: handle.x + handle.width / 2
            height: parent.height
            radius: parent.radius
            color: rootQySlider.tokens.accentColor
        }
    }

    Rectangle {
        id: handle

        anchors.verticalCenter: parent.verticalCenter
        x: rootQySlider.fraction * (rootQySlider.width - width)
        width: rootQySlider.tokens.sliderHandleSize
        height: width
        radius: width / 2
        color: rootQySlider.tokens.accentColor
        border.width: rootQySlider.activeFocus ? 2 : 0
        border.color: rootQySlider.tokens.primaryTextColor
        scale: dragArea.pressed || dragArea.containsMouse ? 1.12 : 1

        Behavior on scale {
            NumberAnimation {
                duration: rootQySlider.tokens.animationDuration
            }
        }
    }

    MouseArea {
        id: dragArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        onPressed: mouse => {
            rootQySlider.forceActiveFocus();
            rootQySlider.dragValue = rootQySlider.valueAt(mouse.x);
            rootQySlider.moved(rootQySlider.dragValue);
        }
        onPositionChanged: mouse => {
            if (!pressed)
                return;

            const next = rootQySlider.valueAt(mouse.x);

            if (next !== rootQySlider.dragValue) {
                rootQySlider.dragValue = next;
                rootQySlider.moved(next);
            }
        }
        onReleased: rootQySlider.committed(rootQySlider.dragValue)
        onWheel: wheel => rootQySlider.committed(rootQySlider.clamp(rootQySlider.value + (wheel.angleDelta.y > 0 ? rootQySlider.step : -rootQySlider.step)))
    }
}
