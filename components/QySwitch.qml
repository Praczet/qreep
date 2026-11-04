import QtQuick

// A plain on/off switch. It reports a click and shows `checked`; the owner decides
// whether that sticks, so a refused save does not leave it lying about the state.
Rectangle {
    id: rootQySwitch

    required property QtObject tokens
    property bool checked: false

    signal toggled

    implicitWidth: tokens.switchWidth
    implicitHeight: tokens.switchHeight
    radius: height / 2
    color: checked ? tokens.accentColor : tokens.controlColor
    border.width: 1
    border.color: checked ? tokens.accentColor : tokens.borderColor

    Rectangle {
        x: rootQySwitch.checked ? parent.width - width - 3 : 3
        anchors.verticalCenter: parent.verticalCenter
        width: parent.height - 6
        height: width
        radius: width / 2
        color: rootQySwitch.checked ? rootQySwitch.tokens.onAccentColor : rootQySwitch.tokens.secondaryTextColor

        Behavior on x {
            NumberAnimation {
                duration: rootQySwitch.tokens.animationDuration
                easing.type: Easing.OutCubic
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: rootQySwitch.toggled()
    }
}
