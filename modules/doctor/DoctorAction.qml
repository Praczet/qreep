import QtQuick

// A small text button on a problem: Copy, Tomorrow, Next week.
Rectangle {
    id: rootDoctorAction

    required property QtObject dt
    required property string text

    signal clicked

    width: label.implicitWidth + 18
    height: label.implicitHeight + 10
    radius: height / 2
    color: mouse.containsMouse ? dt.commandColor : "transparent"
    border.width: 1
    border.color: dt.borderColor

    Text {
        id: label

        anchors.centerIn: parent
        text: rootDoctorAction.text
        color: rootDoctorAction.dt.textColor
        font.pixelSize: rootDoctorAction.dt.metaPixelSize
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: rootDoctorAction.clicked()
    }
}
