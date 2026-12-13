import QtQuick

Text {
    id: rootQuestLogLabel

    required property QtObject theme
    property bool subdued: false

    width: parent.width
    color: subdued ? theme.secondary : theme.on_surface
    font.pixelSize: 13
    textFormat: Text.PlainText
    wrapMode: Text.Wrap
}
