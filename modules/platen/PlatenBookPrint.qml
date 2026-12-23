import QtQuick

// One ink of a book's sheet: its cover in dots, title, author and where you are with it.
// Two passes like PlatenCalendarPrint.
Item {
    id: rootPlatenBookPrint

    required property QtObject pt
    required property bool spot
    required property real side
    // { title, author, series, volume, published, status, medium, rating, cover }, or null for a sample.
    property var book: null

    readonly property var facts: book || ({ title: "Book", author: "Author", series: "", volume: "", published: "", status: "status", medium: "medium", rating: "", cover: "" })
    readonly property real span: width - 2 * side
    readonly property real horizon: height - 64
    readonly property real coverHeight: horizon - 86
    readonly property bool hasCover: cover.status === Image.Ready
    readonly property real coverWidth: hasCover ? Math.min(210, coverHeight * cover.implicitWidth / Math.max(1, cover.implicitHeight)) : coverHeight * 0.66
    readonly property real textWidth: span - coverWidth - 34

    component Caps: Text {
        color: "black"
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.family: rootPlatenBookPrint.pt.calendarCapsFamily
        font.pixelSize: 28
        font.letterSpacing: 3
    }

    Image {
        id: cover

        visible: false
        source: rootPlatenBookPrint.facts.cover ? "file://" + rootPlatenBookPrint.facts.cover.split("/").map(encodeURIComponent).join("/") : ""
        asynchronous: true
        mipmap: true
        sourceSize.height: 700
    }

    // The colour: the spine beside the cover, or a plain cloth binding.
    Item {
        anchors.fill: parent
        visible: rootPlatenBookPrint.spot

        Rectangle {
            x: parent.width - rootPlatenBookPrint.side - width
            y: rootPlatenBookPrint.horizon - height - 8
            width: rootPlatenBookPrint.coverWidth
            height: rootPlatenBookPrint.coverHeight
            visible: !rootPlatenBookPrint.hasCover
            color: "black"
        }
        Rectangle {
            x: parent.width - rootPlatenBookPrint.side - rootPlatenBookPrint.coverWidth - 10
            y: rootPlatenBookPrint.horizon - height - 8
            width: 7
            height: rootPlatenBookPrint.coverHeight
            visible: rootPlatenBookPrint.hasCover
            color: "black"
        }
    }

    Item {
        anchors.fill: parent
        visible: !rootPlatenBookPrint.spot

        Rectangle {
            x: rootPlatenBookPrint.side
            y: 22
            width: rootPlatenBookPrint.span
            height: 5
            color: "black"
        }
        Caps {
            x: rootPlatenBookPrint.side
            y: 36
            width: rootPlatenBookPrint.span - year.width - 20
            text: (rootPlatenBookPrint.facts.series ? rootPlatenBookPrint.facts.series + (rootPlatenBookPrint.facts.volume ? "  " + rootPlatenBookPrint.facts.volume : "") : "Book note").toUpperCase()
        }
        Caps {
            id: year

            x: parent.width - rootPlatenBookPrint.side - width + font.letterSpacing
            y: 36
            text: rootPlatenBookPrint.facts.published
        }

        ShaderEffect {
            property var source: cover
            readonly property real negative: rootPlatenBookPrint.pt.paperColor.hslLightness < 0.4 ? 1 : 0

            x: parent.width - rootPlatenBookPrint.side - width
            y: rootPlatenBookPrint.horizon - height - 8
            width: rootPlatenBookPrint.coverWidth
            height: rootPlatenBookPrint.coverHeight
            visible: rootPlatenBookPrint.hasCover
            fragmentShader: "PlatenCover.frag.qsb"
        }
        // Without a cover: the frame on a cloth binding.
        Rectangle {
            x: parent.width - rootPlatenBookPrint.side - rootPlatenBookPrint.coverWidth + 14
            y: rootPlatenBookPrint.horizon - rootPlatenBookPrint.coverHeight + 6
            width: rootPlatenBookPrint.coverWidth - 28
            height: rootPlatenBookPrint.coverHeight - 28
            visible: !rootPlatenBookPrint.hasCover
            color: "transparent"
            border.width: 4
            border.color: "black"
        }

        Text {
            id: title

            x: rootPlatenBookPrint.side - 2
            y: 84
            width: rootPlatenBookPrint.textWidth
            height: rootPlatenBookPrint.horizon - y - 56
            verticalAlignment: Text.AlignBottom
            color: "black"
            textFormat: Text.PlainText
            text: rootPlatenBookPrint.facts.title.toUpperCase()
            wrapMode: Text.WordWrap
            lineHeight: 0.86
            fontSizeMode: Text.Fit
            minimumPixelSize: 30
            elide: Text.ElideRight
            maximumLineCount: 4
            font.family: rootPlatenBookPrint.pt.calendarCapsFamily
            font.pixelSize: 128
            font.letterSpacing: 2
        }
        Caps {
            x: rootPlatenBookPrint.side
            y: rootPlatenBookPrint.horizon - 46
            width: rootPlatenBookPrint.textWidth
            font.pixelSize: 32
            text: rootPlatenBookPrint.facts.author.toUpperCase()
        }
        Rectangle {
            x: rootPlatenBookPrint.side
            y: rootPlatenBookPrint.horizon
            width: rootPlatenBookPrint.span
            height: 6
            color: "black"
        }
        Caps {
            readonly property var parts: [rootPlatenBookPrint.facts.status, rootPlatenBookPrint.facts.medium, Number(rootPlatenBookPrint.facts.rating) > 0 ? rootPlatenBookPrint.facts.rating + " / 5" : ""]

            x: rootPlatenBookPrint.side
            y: rootPlatenBookPrint.horizon + 18
            width: rootPlatenBookPrint.span
            text: parts.filter(part => part).join("   ·   ").toUpperCase()
        }
    }
}
