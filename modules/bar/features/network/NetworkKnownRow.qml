import QtQuick

// Something you already know, in the popup: click to connect, or to let go.
Rectangle {
    id: rootNetworkKnownRow

    required property QtObject nt
    property string name
    property string side
    property bool connected: false

    signal clicked

    width: parent ? parent.width : 0
    height: rootNetworkKnownRow.nt.panelRowHeight
    radius: height / 2
    opacity: enabled ? 1 : 0.5
    color: knownMouse.containsMouse ? rootNetworkKnownRow.nt.rowHoverColor : "transparent"

    Rectangle {
        x: 13
        anchors.verticalCenter: parent.verticalCenter
        width: 9
        height: 9
        radius: 4.5
        color: rootNetworkKnownRow.connected ? rootNetworkKnownRow.nt.activeColor : "transparent"
        border.width: 1.5
        border.color: rootNetworkKnownRow.connected ? rootNetworkKnownRow.nt.activeColor : rootNetworkKnownRow.nt.faintTextColor
    }

    Text {
        x: 34
        width: parent.width - x - sideText.width - 24
        anchors.verticalCenter: parent.verticalCenter
        text: rootNetworkKnownRow.name
        textFormat: Text.PlainText
        color: rootNetworkKnownRow.nt.primaryTextColor
        font.pixelSize: rootNetworkKnownRow.nt.bodyPixelSize
        elide: Text.ElideRight
    }

    Text {
        id: sideText

        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        text: knownMouse.containsMouse ? (rootNetworkKnownRow.connected ? "disconnect" : "connect") : rootNetworkKnownRow.side
        color: knownMouse.containsMouse ? rootNetworkKnownRow.nt.activeColor : rootNetworkKnownRow.nt.faintTextColor
        font.pixelSize: rootNetworkKnownRow.nt.smallPixelSize
    }

    MouseArea {
        id: knownMouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: rootNetworkKnownRow.clicked()
    }
}
