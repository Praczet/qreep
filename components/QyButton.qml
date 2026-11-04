import QtQuick

// Text and/or icon button. `checked` makes it a toggle that shows its state.
Rectangle {
    id: rootQyButton

    required property QtObject tokens
    property string text: ""
    property string icon: ""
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

    Text {
        id: label

        anchors.centerIn: parent
        text: rootQyButton.icon + (rootQyButton.icon.length > 0 && rootQyButton.text.length > 0 ? "  " : "") + rootQyButton.text
        color: rootQyButton.checked ? rootQyButton.tokens.accentColor : rootQyButton.tokens.primaryTextColor
        font.family: rootQyButton.tokens.iconFontFamily
        font.pixelSize: rootQyButton.tokens.bodyPixelSize
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: rootQyButton.clicked()
    }
}
