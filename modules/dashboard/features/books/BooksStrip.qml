import QtQuick

// A label and a row of small covers, with stars and a date under those that are finished.
Column {
    id: rootBooksStrip

    required property QtObject block
    property string label: ""
    property var books: []
    property real coverWidth: 58
    property bool showFinished: false

    spacing: 4

    Text {
        text: rootBooksStrip.label
        color: rootBooksStrip.block.dt.secondaryTextColor
        font.pixelSize: rootBooksStrip.block.dt.metaPixelSize
        font.bold: true
    }

    Row {
        spacing: rootBooksStrip.block.coverGap

        Repeater {
            model: rootBooksStrip.books

            Column {
                id: place

                required property var modelData

                width: rootBooksStrip.coverWidth
                spacing: 2

                BooksCover {
                    width: parent.width
                    height: width * 1.5
                    theme: rootBooksStrip.block.theme
                    book: place.modelData
                    onHoveredChanged: rootBooksStrip.block.point(place.modelData, hovered)
                }

                Text {
                    visible: rootBooksStrip.showFinished
                    width: parent.width
                    // Kept when there is no rating, so the dates stay in line.
                    height: 12
                    horizontalAlignment: Text.AlignHCenter
                    text: rootBooksStrip.block.stars(place.modelData.rating)
                    color: rootBooksStrip.block.dt.accentColor
                    font.pixelSize: 9
                }

                Text {
                    visible: rootBooksStrip.showFinished
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: Qt.formatDate(new Date(place.modelData.finished + "T12:00:00"), "d MMM")
                    color: rootBooksStrip.block.dt.secondaryTextColor
                    font.pixelSize: 10
                }
            }
        }
    }
}
