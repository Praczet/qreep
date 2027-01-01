import QtQuick

// The photo of a dish, or a cloth with its name on it, as a book without a cover has.
Item {
    id: rootQookbookPhoto

    required property QtObject st
    required property var recipe
    property int capsPixelSize: 25

    Image {
        id: photo

        anchors.fill: parent
        source: rootQookbookPhoto.recipe && rootQookbookPhoto.recipe.cover ? "file://" + rootQookbookPhoto.recipe.cover.split("/").map(encodeURIComponent).join("/") : ""
        sourceSize.width: 900
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        mipmap: true
    }

    Rectangle {
        anchors.fill: parent
        visible: photo.status !== Image.Ready
        color: rootQookbookPhoto.st.cloth(rootQookbookPhoto.recipe ? rootQookbookPhoto.recipe.title : "")

        Rectangle {
            anchors.fill: parent
            anchors.margins: 8
            color: "transparent"
            border.color: rootQookbookPhoto.st.gildingColor
            opacity: 0.5
        }
        Text {
            anchors.fill: parent
            anchors.margins: 18
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.Wrap
            fontSizeMode: Text.Fit
            minimumPixelSize: 12
            textFormat: Text.PlainText
            color: rootQookbookPhoto.st.gildingColor
            font.family: rootQookbookPhoto.st.capsFamily
            font.pixelSize: rootQookbookPhoto.capsPixelSize
            font.letterSpacing: 1
            text: rootQookbookPhoto.recipe ? rootQookbookPhoto.recipe.title.toUpperCase() : ""
        }
    }
}
