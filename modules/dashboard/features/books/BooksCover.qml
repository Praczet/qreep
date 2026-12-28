import QtQuick

// A book's cover standing on the foot of its place, or a cloth binding with the title on it.
Item {
    id: rootBooksCover

    required property QtObject theme
    // With `title`, `series` and `cover`, the path of a picture or empty.
    property var book: ({})
    readonly property bool hovered: hover.hovered
    // Gilding on cloth, whatever the theme.
    readonly property color gildingColor: "#f0dfb8"

    Image {
        id: picture

        readonly property bool ready: status === Image.Ready
        // Audiobook covers are square, so the whole picture is fitted in.
        readonly property real fit: ready ? Math.min(parent.width / implicitWidth, parent.height / implicitHeight) : 0

        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: implicitWidth * fit
        height: implicitHeight * fit
        source: rootBooksCover.book.cover ? "file://" + rootBooksCover.book.cover.split("/").map(encodeURIComponent).join("/") : ""
        sourceSize.width: 200
        asynchronous: true
        mipmap: true
    }

    Rectangle {
        anchors.fill: parent
        visible: picture.status !== Image.Ready && picture.status !== Image.Loading
        // Books of one series are bound alike, in the same colour as on Platen's shelf.
        color: Qt.hsva(Array.from(rootBooksCover.book.series || rootBooksCover.book.title || "").reduce((sum, letter) => (sum * 31 + letter.charCodeAt(0)) % 997, 7) / 997, 0.45, 0.36, 1)

        Rectangle {
            anchors.fill: parent
            anchors.margins: 3
            color: "transparent"
            border.color: rootBooksCover.gildingColor
            opacity: 0.5
        }

        Text {
            anchors.fill: parent
            anchors.margins: 7
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.WordWrap
            fontSizeMode: Text.Fit
            minimumPixelSize: 8
            font.pixelSize: 16
            font.family: rootBooksCover.theme.modules.platen.calendarCapsFamily
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: rootBooksCover.gildingColor
            text: String(rootBooksCover.book.title || "").toUpperCase()
        }
    }

    HoverHandler {
        id: hover
    }
}
