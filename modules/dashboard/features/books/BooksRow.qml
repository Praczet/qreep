import QtQuick

// One book line in the Books card: medium icon, title, and a right-hand detail.
Row {
    id: rootBooksRow

    required property QtObject block
    property var book: ({})
    property string detail: ""
    property real detailWidth: 130

    width: parent ? parent.width : 0
    spacing: 6

    BooksMediumIcon {
        anchors.verticalCenter: parent.verticalCenter
        block: rootBooksRow.block
        medium: rootBooksRow.book.medium || "other"
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: rootBooksRow.width - 26 - rootBooksRow.detailWidth - 6
        text: rootBooksRow.book.title || ""
        color: rootBooksRow.block.dt.primaryTextColor
        font.pixelSize: rootBooksRow.block.dt.bodyPixelSize
        elide: Text.ElideRight
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: rootBooksRow.detailWidth
        horizontalAlignment: Text.AlignRight
        text: rootBooksRow.detail
        color: rootBooksRow.block.dt.secondaryTextColor
        font.pixelSize: rootBooksRow.block.dt.metaPixelSize
        elide: Text.ElideRight
    }
}
