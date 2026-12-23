import QtQuick
import "../../../../components" as Components

// The cable, Wi-Fi or Bluetooth in the popup: how it is, and its switch if it has one.
Item {
    id: rootNetworkKindRow

    required property QtObject theme
    readonly property QtObject nt: theme.modules.bar.network
    readonly property QtObject tokens: theme.modules.qyuiLook
    property string icon
    property string label
    property string value
    property bool active: false
    property bool switchable: false
    property bool switchEnabled: true
    property bool on: false

    signal switched
    signal clicked

    width: parent ? parent.width : 0
    height: 44

    MouseArea {
        id: kindMouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: rootNetworkKindRow.clicked()
    }

    Text {
        id: kindIcon

        anchors.verticalCenter: parent.verticalCenter
        width: 34
        text: rootNetworkKindRow.icon
        color: rootNetworkKindRow.active ? rootNetworkKindRow.nt.activeColor : rootNetworkKindRow.nt.faintTextColor
        font.family: rootNetworkKindRow.theme.iconFontFamily
        font.pixelSize: rootNetworkKindRow.nt.iconPixelSize + 2
    }

    Column {
        anchors {
            left: kindIcon.right
            right: kindSwitch.visible ? kindSwitch.left : parent.right
            rightMargin: 12
            verticalCenter: parent.verticalCenter
        }

        Text {
            width: parent.width
            text: rootNetworkKindRow.value
            textFormat: Text.PlainText
            color: kindMouse.containsMouse ? rootNetworkKindRow.nt.activeColor : rootNetworkKindRow.active ? rootNetworkKindRow.nt.primaryTextColor : rootNetworkKindRow.nt.secondaryTextColor
            font.pixelSize: rootNetworkKindRow.nt.bodyPixelSize + 2
            elide: Text.ElideRight
        }

        Text {
            width: parent.width
            text: rootNetworkKindRow.label
            textFormat: Text.PlainText
            color: rootNetworkKindRow.nt.faintTextColor
            font.pixelSize: rootNetworkKindRow.nt.headingPixelSize
            elide: Text.ElideRight
        }
    }

    Components.QySwitch {
        id: kindSwitch

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: rootNetworkKindRow.switchable
        enabled: rootNetworkKindRow.switchEnabled
        opacity: enabled ? 1 : 0.45
        tokens: rootNetworkKindRow.tokens
        checked: rootNetworkKindRow.on
        onToggled: rootNetworkKindRow.switched()
    }
}
