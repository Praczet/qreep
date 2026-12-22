import QtQuick

// A small outlined button, for the things in the Upchecker panel that are not the update.
Rectangle {
    id: rootUpcheckerQuietButton

    required property QtObject ut
    property string label
    signal clicked

    width: quietLabel.implicitWidth + 26
    height: 28
    radius: 14
    color: quietMouse.containsMouse && enabled ? rootUpcheckerQuietButton.ut.fieldColor : "transparent"
    border.width: 1
    border.color: rootUpcheckerQuietButton.ut.borderColor
    opacity: enabled ? 1 : 0.45

    Text {
        id: quietLabel

        anchors.centerIn: parent
        text: rootUpcheckerQuietButton.label
        color: quietMouse.containsMouse && rootUpcheckerQuietButton.enabled ? rootUpcheckerQuietButton.ut.accentColor : rootUpcheckerQuietButton.ut.dimColor
        font.pixelSize: rootUpcheckerQuietButton.ut.smallPixelSize
    }

    MouseArea {
        id: quietMouse

        anchors.fill: parent
        hoverEnabled: true
        enabled: rootUpcheckerQuietButton.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: rootUpcheckerQuietButton.clicked()
    }
}
