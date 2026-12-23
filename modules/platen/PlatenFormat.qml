import QtQuick

// How a book was read, as the label on the edge of a library shelf.
Rectangle {
    id: rootPlatenFormat

    required property QtObject pt
    required property string medium
    property int size: 15
    readonly property var look: /audio/.test(medium) ? ["󰋋", "#e0a13c"] : /kindle|ebook|e-book/.test(medium) ? ["󰂿", "#7fb2c9"] : /paper|print|hard/.test(medium) ? ["󰂺", "#a9b97c"] : ["", "#b9b0a0"]

    visible: medium.length > 0
    width: label.width + size
    height: size + 8
    radius: 3
    color: look[1]

    Text {
        id: label

        anchors.centerIn: parent
        color: "#1f1a16"
        textFormat: Text.PlainText
        text: (rootPlatenFormat.look[0] ? rootPlatenFormat.look[0] + " " : "") + rootPlatenFormat.medium.toUpperCase()
        font.family: rootPlatenFormat.pt.calendarCapsFamily
        font.pixelSize: rootPlatenFormat.size
        font.letterSpacing: 1.5
    }
}
