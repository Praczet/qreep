import QtQuick

// A rounded button for the Triage page: quiet by default, tinted with `tone` when
// active (the current decision, the chosen filter). `count` shows after the label.
Rectangle {
    id: rootTriagePill

    required property QtObject tt
    property string label
    property string count: ""
    property color tone: tt.dimColor
    property bool active: false

    signal clicked

    implicitWidth: pillRow.implicitWidth + 28
    implicitHeight: 32
    radius: height / 2
    color: active ? Qt.alpha(tone, 0.2) : pillMouse.containsMouse && enabled ? tt.fieldColor : "transparent"
    border.width: 1
    border.color: active ? tone : pillMouse.containsMouse && enabled ? Qt.alpha(tone, 0.6) : tt.borderColor
    opacity: enabled ? 1 : 0.4

    Behavior on color {
        ColorAnimation {
            duration: 160
        }
    }

    Row {
        id: pillRow

        anchors.centerIn: parent
        spacing: 7

        Text {
            text: rootTriagePill.label
            color: rootTriagePill.active || pillMouse.containsMouse && rootTriagePill.enabled ? rootTriagePill.tone : rootTriagePill.tt.dimColor
            font.pixelSize: rootTriagePill.tt.smallPixelSize
            font.weight: rootTriagePill.active ? Font.DemiBold : Font.Normal
        }

        Text {
            visible: rootTriagePill.count.length > 0
            text: rootTriagePill.count
            color: rootTriagePill.tt.faintColor
            font.pixelSize: rootTriagePill.tt.smallPixelSize - 1
        }
    }

    MouseArea {
        id: pillMouse

        anchors.fill: parent
        hoverEnabled: true
        enabled: rootTriagePill.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: rootTriagePill.clicked()
    }
}
