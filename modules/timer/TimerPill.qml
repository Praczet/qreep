import QtQuick

// A rounded button for the timer page. Quiet by default, tinted when active (the chosen
// mode or preset), filled when it is the main thing to press. Tab reaches it, Enter
// presses it.
Rectangle {
    id: rootTimerPill

    required property QtObject tt
    property string label
    property bool active: false
    property bool filled: false
    property color tone: tt.accentColor
    readonly property bool lit: active || activeFocus || pillMouse.containsMouse

    signal clicked

    activeFocusOnTab: true
    implicitWidth: pillLabel.implicitWidth + (filled ? 48 : 32)
    implicitHeight: tt.controlHeight
    radius: height / 2
    color: filled ? Qt.alpha(tone, pillMouse.containsMouse ? 1 : 0.88) : active ? Qt.alpha(tone, 0.2) : pillMouse.containsMouse ? tt.fieldColor : "transparent"
    border.width: activeFocus ? 2 : 1
    border.color: activeFocus ? (filled ? tt.textColor : tone) : active ? tone : lit ? Qt.alpha(tone, 0.6) : tt.borderColor

    Behavior on color {
        ColorAnimation {
            duration: 160
        }
    }

    Text {
        id: pillLabel

        anchors.centerIn: parent
        text: rootTimerPill.label
        color: rootTimerPill.filled ? rootTimerPill.tt.onAccentColor : rootTimerPill.lit ? rootTimerPill.tone : rootTimerPill.tt.dimColor
        font.pixelSize: rootTimerPill.tt.bodyPixelSize
        font.weight: rootTimerPill.active || rootTimerPill.filled ? Font.DemiBold : Font.Normal
    }

    MouseArea {
        id: pillMouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: rootTimerPill.clicked()
    }

    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
}
