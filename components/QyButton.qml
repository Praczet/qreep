import QtQuick

// Text and/or icon button. `checked` makes it a toggle that shows its state.
Rectangle {
    id: rootQyButton

    required property QtObject tokens
    property string text: ""
    property string icon: ""
    property int iconPixelSize: tokens.bodyPixelSize
    property bool checked: false

    signal clicked

    implicitWidth: label.implicitWidth + (text.length > 0 ? tokens.buttonPadding * 2 : 0)
    implicitHeight: tokens.buttonHeight
    width: text.length > 0 ? implicitWidth : implicitHeight
    radius: tokens.controlRadius
    opacity: enabled ? 1 : 0.45
    color: checked ? tokens.selectedColor : (mouse.containsMouse ? tokens.hoverColor : tokens.controlColor)
    border.width: 1
    border.color: checked ? tokens.accentColor : tokens.borderColor

    Row {
        id: label

        anchors.centerIn: parent
        spacing: Math.round(rootQyButton.tokens.bodyPixelSize * 1.2)

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: text.length > 0
            text: rootQyButton.icon
            color: rootQyButton.checked ? rootQyButton.tokens.accentColor : rootQyButton.tokens.primaryTextColor
            font.family: rootQyButton.tokens.iconFontFamily
            font.pixelSize: rootQyButton.iconPixelSize
        }

        // `textFontFamily` is optional; without it words use the icon font.
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: text.length > 0
            text: rootQyButton.text
            color: rootQyButton.checked ? rootQyButton.tokens.accentColor : rootQyButton.tokens.primaryTextColor
            font.family: rootQyButton.tokens.textFontFamily || rootQyButton.tokens.iconFontFamily
            font.pixelSize: rootQyButton.tokens.bodyPixelSize
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: rootQyButton.clicked()
    }
}
