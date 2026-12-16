import QtQuick
import Quickshell
import Quickshell.Io

// Books from the Logseq book pages (`type:: book`): what is in progress, what is
// next, what was finished lately, and a count for the year. It reads only the
// page properties through grep; the page text and takeaways stay in Logseq.
Item {
    id: rootBooksBlock

    required property QtObject theme
    property var config: ({})

    readonly property QtObject dt: theme.modules.dashboard
    readonly property string pagesDir: expandHome(String(config.pagesDir || "~/Notes/Logseq/pages"))
    readonly property int nextLimit: Number(config.nextLimit ?? 3)
    readonly property int finishedLimit: Number(config.finishedLimit ?? 5)

    property var books: []
    property string error: ""

    readonly property var current: books.filter(book => book.status === "in-progress" || book.status === "reading")
    readonly property var upNext: books.filter(book => book.status === "to-read").sort(bySeries).slice(0, nextLimit)
    readonly property var finished: books.filter(book => book.status === "finished" && book.finished.length > 0).sort((left, right) => left.finished < right.finished ? 1 : left.finished > right.finished ? -1 : 0)
    readonly property string year: Qt.formatDate(new Date(), "yyyy")
    readonly property int finishedThisYear: finished.filter(book => book.finished.indexOf(year) === 0).length
    readonly property int finishedLast30: {
        const since = Qt.formatDate(new Date(Date.now() - 30 * 86400000), "yyyy-MM-dd");

        return finished.filter(book => book.finished >= since).length;
    }

    clip: true

    // Every card holds every block type; only the visible one runs grep.
    Process {
        running: rootBooksBlock.visible
        command: ["sh", "-c", "cd \"$1\" || exit 1; grep -l -Z -E '^type::[[:space:]]*book[[:space:]]*$' -- *.md | xargs -0 -r grep -H -E '^(title|author|series|volume|status|medium|rating|finished)::'", "sh", rootBooksBlock.pagesDir]

        stdout: StdioCollector {
            onStreamFinished: rootBooksBlock.load(text)
        }

        onExited: exitCode => {
            if (exitCode !== 0 && rootBooksBlock.books.length === 0)
                rootBooksBlock.error = "No book pages found in " + rootBooksBlock.pagesDir;
        }
    }

    function expandHome(path) {
        return path.indexOf("~/") === 0 ? Quickshell.env("HOME") + path.slice(1) : path;
    }

    // "[[Will Wight]], [[Someone]]" -> "Will Wight, Someone"
    function plain(value) {
        return String(value || "").replace(/\[\[|\]\]/g, "").trim();
    }

    function load(text) {
        const byFile = {};

        String(text || "").split("\n").forEach(line => {
            const match = line.match(/^(.+?\.md):([a-z]+)::\s*(.*)$/);

            if (!match)
                return;

            const book = byFile[match[1]] || (byFile[match[1]] = {
                    title: match[1].replace(/\.md$/, ""),
                    author: "",
                    series: "",
                    volume: "",
                    status: "",
                    medium: "",
                    rating: 0,
                    finished: ""
                });
            const value = plain(match[3]);

            if (match[2] === "rating")
                book.rating = Number(value) || 0;
            else if (match[2] === "finished")
                book.finished = /^\d{4}-\d{2}-\d{2}$/.test(value) && value.indexOf("0000") !== 0 ? value : "";
            else if (match[2] === "status")
                book.status = value.toLowerCase();
            else if (value.length > 0)
                book[match[2]] = value;
        });

        books = Object.keys(byFile).map(key => byFile[key]);
        error = books.length === 0 ? "No book pages found in " + pagesDir : "";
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

    component SectionLabel: Text {
        color: rootBooksBlock.dt.secondaryTextColor
        font.pixelSize: rootBooksBlock.dt.metaPixelSize
        font.bold: true
        topPadding: 8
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

    Column {
        visible: rootBooksBlock.books.length > 0
        anchors.fill: parent
        spacing: 4

        Text {
            text: rootBooksBlock.current.length > 0 && rootBooksBlock.current[0].medium === "audio" ? "Now listening" : "Now reading"
            color: rootBooksBlock.dt.secondaryTextColor
            font.pixelSize: rootBooksBlock.dt.metaPixelSize
            font.bold: true
        }

        Repeater {
            model: rootBooksBlock.current

            Column {
                required property var modelData

                width: parent.width
                spacing: 2

                Text {
                    width: parent.width
                    text: modelData.title
                    color: rootBooksBlock.dt.primaryTextColor
                    font.pixelSize: 26
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    text: modelData.author
                    color: rootBooksBlock.dt.accentColor
                    font.pixelSize: rootBooksBlock.dt.bodyPixelSize + 1
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    visible: modelData.series.length > 0
                    text: rootBooksBlock.seriesLine(modelData)
                    color: rootBooksBlock.dt.secondaryTextColor
                    font.pixelSize: rootBooksBlock.dt.bodyPixelSize
                    elide: Text.ElideRight
                }
            }
        }

        Text {
            visible: rootBooksBlock.current.length === 0
            text: "Nothing in progress."
            color: rootBooksBlock.dt.primaryTextColor
            font.pixelSize: 22
        }

        SectionLabel {
            visible: rootBooksBlock.upNext.length > 0
            text: "Up next"
        }

        Repeater {
            model: rootBooksBlock.upNext

            Row {
                required property var modelData

                width: parent.width
                spacing: 10

                Text {
                    width: parent.width * 0.55
                    text: modelData.title
                    color: rootBooksBlock.dt.primaryTextColor
                    font.pixelSize: rootBooksBlock.dt.bodyPixelSize
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width * 0.45 - 10
                    horizontalAlignment: Text.AlignRight
                    text: rootBooksBlock.seriesLine(modelData, true)
                    color: rootBooksBlock.dt.secondaryTextColor
                    font.pixelSize: rootBooksBlock.dt.metaPixelSize
                    elide: Text.ElideRight
                }
            }
        }

        SectionLabel {
            visible: rootBooksBlock.finished.length > 0
            text: "Finished lately"
        }

        Repeater {
            model: rootBooksBlock.finished.slice(0, rootBooksBlock.finishedLimit)

            Row {
                required property var modelData

                width: parent.width
                spacing: 10

                Text {
                    width: parent.width - 150
                    text: modelData.title
                    color: rootBooksBlock.dt.primaryTextColor
                    font.pixelSize: rootBooksBlock.dt.bodyPixelSize
                    elide: Text.ElideRight
                }

                Text {
                    width: 64
                    text: rootBooksBlock.stars(modelData.rating)
                    color: rootBooksBlock.dt.accentColor
                    font.pixelSize: rootBooksBlock.dt.metaPixelSize
                }

                Text {
                    width: 66
                    horizontalAlignment: Text.AlignRight
                    text: Qt.formatDate(new Date(modelData.finished + "T12:00:00"), "dd MMM")
                    color: rootBooksBlock.dt.secondaryTextColor
                    font.pixelSize: rootBooksBlock.dt.metaPixelSize
                }
            }
        }

        Text {
            topPadding: 10
            width: parent.width
            text: rootBooksBlock.finishedThisYear + " finished in " + rootBooksBlock.year + " · " + rootBooksBlock.finishedLast30 + " in the last 30 days"
            color: rootBooksBlock.dt.secondaryTextColor
            font.pixelSize: rootBooksBlock.dt.metaPixelSize
            elide: Text.ElideRight
        }
    }
}
