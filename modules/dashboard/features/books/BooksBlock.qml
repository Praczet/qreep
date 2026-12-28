import QtQuick
import Quickshell.Io
import "BooksMedia.js" as Media

// Books from the Logseq book pages (`type:: book`): covers of what is in progress, what is next
// and what was finished lately, and reading stats by medium (audio, ebook, book): per year, per
// month of this year, and per day of this month. Platen's book tool reads the pages; it leaves
// the text of your notes out.
Item {
    id: rootBooksBlock

    required property QtObject theme
    property var config: ({})

    readonly property QtObject dt: theme.modules.dashboard
    readonly property string tool: decodeURIComponent(String(Qt.resolvedUrl("../../../../tools/platen/book")).replace("file://", ""))
    readonly property int nextLimit: Number(config.nextLimit ?? 3)
    readonly property int finishedLimit: Number(config.finishedLimit ?? 3)
    readonly property bool showStats: config.showStats !== false
    readonly property real statsHeight: showStats ? 300 : 0
    readonly property string iconFont: theme.iconFontFamily
    readonly property var mediumColors: ({
            audio: theme.primary,
            ebook: theme.tertiary,
            book: theme.successColor,
            other: dt.secondaryTextColor
        })
    readonly property var mediumIcons: Media.icons
    readonly property int coverGap: 8
    readonly property int stripGap: 20
    readonly property var lately: finished.slice(0, finishedLimit)
    // Both strips share the width, so their covers are of one size.
    readonly property int stripCount: Math.max(1, upNext.length + lately.length)
    readonly property real stripCoverWidth: Math.min(58, Math.floor((width - stripGap - coverGap * Math.max(0, stripCount - 2)) / stripCount))
    // More than two at once are covers only, or no title would be readable.
    readonly property bool showTitles: current.length <= 2

    property var books: []
    property string error: ""
    // The book under the mouse.
    property var pointed: null

    readonly property var current: books.filter(book => book.status === "in-progress" || book.status === "reading")
    readonly property var upNext: books.filter(book => book.status === "to-read").sort(bySeries).slice(0, nextLimit)
    readonly property var finished: books.filter(book => book.status === "finished" && book.finished.length > 0).sort((left, right) => left.finished < right.finished ? 1 : left.finished > right.finished ? -1 : 0)

    clip: true

    // Every card holds every block type; only the visible one reads the pages.
    Process {
        running: rootBooksBlock.visible
        command: [rootBooksBlock.tool, "shelf", "--no-notes"]

        stdout: StdioCollector {
            id: list
        }
        stderr: StdioCollector {
            id: problem
        }

        onExited: exitCode => Qt.callLater(rootBooksBlock.load, exitCode, list.text, problem.text)
    }

    function load(exitCode, text, complaint) {
        try {
            if (exitCode !== 0)
                throw new Error(complaint.trim() || tool + " stopped with exit status " + exitCode + ".");
            books = JSON.parse(text).books.map(book => Object.assign(book, {
                        medium: Media.mediumOf(book.medium)
                    }));
            error = books.length === 0 ? "No book pages yet. A page with type:: book in Logseq shows up here." : "";
        } catch (failure) {
            // The list from before is still good enough to show.
            if (books.length === 0)
                error = failure.message;
            console.warn("dashboard books:", failure.message);
        }
    }

    function point(book, isOver) {
        if (isOver)
            pointed = book;
        else if (pointed === book)
            pointed = null;
    }

    function bySeries(left, right) {
        const leftKey = left.series + String(left.volume).padStart(4, "0");
        const rightKey = right.series + String(right.volume).padStart(4, "0");

        return leftKey < rightKey ? -1 : leftKey > rightKey ? 1 : 0;
    }

    function seriesLine(book, compact) {
        if (!book.series)
            return book.author;

        return book.series.replace(/ - Series$/, "") + (book.volume ? (compact ? " #" : " · book ") + book.volume : "");
    }

    function stars(rating) {
        return rating > 0 ? "★".repeat(Math.min(5, rating)) : "";
    }

    function mediumColor(medium) {
        return mediumColors[medium] || mediumColors.other;
    }

    Text {
        visible: rootBooksBlock.error.length > 0
        anchors.centerIn: parent
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: rootBooksBlock.error
        color: rootBooksBlock.dt.secondaryTextColor
        font.pixelSize: rootBooksBlock.dt.bodyPixelSize
    }

    // Lists on top; they get whatever the stats leave and clip if a lot is in progress.
    Item {
        visible: rootBooksBlock.books.length > 0
        width: parent.width
        height: parent.height - rootBooksBlock.statsHeight
        clip: true

        Column {
            width: parent.width
            spacing: 5

            Text {
                text: rootBooksBlock.current.length > 0 && rootBooksBlock.current.every(book => book.medium === "audio") ? "Now listening" : "Now reading"
                color: rootBooksBlock.dt.secondaryTextColor
                font.pixelSize: rootBooksBlock.dt.metaPixelSize
                font.bold: true
            }

            Row {
                id: reading

                width: parent.width
                spacing: 16

                readonly property int count: rootBooksBlock.current.length
                readonly property real placeWidth: (width - spacing * (count - 1)) / Math.max(1, count)

                Repeater {
                    model: rootBooksBlock.current

                    Row {
                        id: place

                        required property var modelData

                        width: reading.placeWidth
                        spacing: 10

                        BooksCover {
                            id: cover

                            width: Math.min(64, place.width)
                            height: width * 1.5
                            theme: rootBooksBlock.theme
                            book: place.modelData
                            onHoveredChanged: rootBooksBlock.point(place.modelData, hovered)
                        }

                        Column {
                            visible: rootBooksBlock.showTitles
                            anchors.verticalCenter: parent.verticalCenter
                            width: place.width - cover.width - place.spacing
                            spacing: 3

                            Text {
                                width: parent.width
                                text: place.modelData.title
                                color: rootBooksBlock.dt.primaryTextColor
                                font.pixelSize: reading.count === 1 ? 20 : 16
                                wrapMode: Text.WordWrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                            }

                            Text {
                                width: parent.width
                                text: place.modelData.author
                                color: rootBooksBlock.dt.accentColor
                                font.pixelSize: rootBooksBlock.dt.metaPixelSize
                                elide: Text.ElideRight
                            }

                            BooksMediumIcon {
                                block: rootBooksBlock
                                medium: place.modelData.medium
                            }
                        }
                    }
                }
            }

            Text {
                visible: rootBooksBlock.current.length === 0
                text: "Nothing in progress."
                color: rootBooksBlock.dt.primaryTextColor
                font.pixelSize: 20
            }

            Item {
                width: 1
                height: 4
            }

            Row {
                spacing: rootBooksBlock.stripGap

                BooksStrip {
                    visible: books.length > 0
                    block: rootBooksBlock
                    label: "Up next"
                    books: rootBooksBlock.upNext
                    coverWidth: rootBooksBlock.stripCoverWidth
                }

                BooksStrip {
                    visible: books.length > 0
                    block: rootBooksBlock
                    label: "Finished lately"
                    books: rootBooksBlock.lately
                    coverWidth: rootBooksBlock.stripCoverWidth
                    showFinished: true
                }
            }

            // The covers have no titles, so this names the one under the mouse.
            Row {
                width: parent.width
                height: 18
                spacing: 6
                opacity: rootBooksBlock.pointed ? 1 : 0

                BooksMediumIcon {
                    block: rootBooksBlock
                    medium: rootBooksBlock.pointed ? rootBooksBlock.pointed.medium : "other"
                }

                Text {
                    width: parent.width - 26
                    text: rootBooksBlock.pointed ? rootBooksBlock.pointed.title + " · " + rootBooksBlock.seriesLine(rootBooksBlock.pointed, true) : ""
                    color: rootBooksBlock.dt.primaryTextColor
                    font.pixelSize: rootBooksBlock.dt.metaPixelSize
                    elide: Text.ElideRight
                }
            }
        }
    }

    BooksStats {
        visible: rootBooksBlock.showStats && rootBooksBlock.books.length > 0
        anchors.bottom: parent.bottom
        width: parent.width
        height: rootBooksBlock.statsHeight
        theme: rootBooksBlock.theme
        books: rootBooksBlock.books
        yearCount: Number(rootBooksBlock.config.years ?? 3)
        mediumColors: rootBooksBlock.mediumColors
    }
}
