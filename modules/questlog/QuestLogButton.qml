import QtQuick
import QtQuick.Controls

Button {
    id: rootQuestLogButton

    required property QtObject theme
    property bool selected: false
    property bool iconOnly: false

    implicitHeight: iconOnly ? 24 : 32
    implicitWidth: iconOnly ? 25 : implicitContentWidth + leftPadding + rightPadding
    leftPadding: iconOnly ? 0 : 10
    rightPadding: iconOnly ? 0 : 10

    contentItem: Text {
        text: rootQuestLogButton.text
        textFormat: Text.PlainText
        color: rootQuestLogButton.selected ? rootQuestLogButton.theme.primary : rootQuestLogButton.theme.on_surface
        font.pixelSize: 13
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: rootQuestLogButton.iconOnly ? Text.AlignHCenter : Text.AlignLeft
        elide: Text.ElideRight
    }

    background: Rectangle {
        radius: 7
        color: rootQuestLogButton.down || rootQuestLogButton.hovered || rootQuestLogButton.selected
            ? rootQuestLogButton.theme.surfaceContainerHigh : rootQuestLogButton.iconOnly ? "transparent" : rootQuestLogButton.theme.surfaceContainerLow
        border.color: rootQuestLogButton.activeFocus || rootQuestLogButton.selected ? rootQuestLogButton.theme.primary : rootQuestLogButton.iconOnly ? "transparent" : rootQuestLogButton.theme.outline
    }
}
