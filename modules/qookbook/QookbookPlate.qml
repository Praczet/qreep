import QtQuick
import "../../components"

// A dish on a round plate: its photo, or its first letter on the cloth it has on the shelf.
Rectangle {
    id: rootQookbookPlate

    required property QtObject st
    property string title: ""
    property string cover: ""

    height: width
    radius: width / 2
    color: st.cloth(title)

    Text {
        anchors.centerIn: parent
        color: rootQookbookPlate.st.gildingColor
        font.family: rootQookbookPlate.st.capsFamily
        font.pixelSize: Math.max(1, rootQookbookPlate.width * 0.46)
        textFormat: Text.PlainText
        text: rootQookbookPlate.title.slice(0, 1).toUpperCase()
    }
    QyPicture {
        enabled: false
        size: rootQookbookPlate.width
        tone: rootQookbookPlate.st.textColor
        iconFontFamily: rootQookbookPlate.st.iconFontFamily
        pictures: rootQookbookPlate.cover ? [{ url: "file://" + rootQookbookPlate.cover.split("/").map(encodeURIComponent).join("/") }] : []
    }
}
