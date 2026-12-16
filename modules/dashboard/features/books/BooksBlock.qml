import QtQuick
import Quickshell
import Quickshell.Io

// Books from the Logseq book pages (`type:: book`): what is in progress, what is
// next, what was finished lately, and reading stats by medium (audio, ebook,
// book): per year, per month of this year, and per day of this month. It reads
// only the page properties through grep; the page text stays in Logseq.
Item {
    id: rootBooksBlock

    required property QtObject theme
    property var config: ({})

    readonly property QtObject dt: theme.modules.dashboard
    readonly property string pagesDir: expandHome(String(config.pagesDir || "~/Notes/Logseq/pages"))
    readonly property int nextLimit: Number(config.nextLimit ?? 3)
    readonly property int finishedLimit: Number(config.finishedLimit ?? 3)
    readonly property int yearCount: Number(config.years ?? 3)
    readonly property bool showStats: config.showStats !== false
    readonly property real statsHeight: showStats ? 300 : 0
    readonly property string iconFont: theme.iconFontFamily
    readonly property var mediumColors: ({
            audio: theme.successColor,
            ebook: theme.tertiary,
            book: theme.primary,
            other: dt.secondaryTextColor
        })
    readonly property var mediumIcons: ({
            audio: String.fromCodePoint(0xf02cb),
            ebook: String.fromCodePoint(0xf04f6),
            book: String.fromCodePoint(0xf00ba),
            other: String.fromCodePoint(0xf00ba)
        })

    property var books: []
    property string error: ""

    readonly property var current: books.filter(book => book.status === "in-progress" || book.status === "reading")
    readonly property var upNext: books.filter(book => book.status === "to-read").sort(bySeries).slice(0, nextLimit)
    readonly property var finished: books.filter(book => book.status === "finished" && book.finished.length > 0).sort((left, right) => left.finished < right.finished ? 1 : left.finished > right.finished ? -1 : 0)
    readonly property date today: new Date()
    readonly property string year: Qt.formatDate(today, "yyyy")
    readonly property string month: Qt.formatDate(today, "yyyy-MM")
    readonly property var thisYear: finished.filter(book => book.finished.indexOf(year) === 0)
    readonly property var thisYearCounts: countByMedium(thisYear)
    // The last few years that have any finished book, oldest first.
    readonly property var years: {
        const found = {};

        finished.forEach(book => found[book.finished.slice(0, 4)] = true);
        return Object.keys(found).sort().slice(-yearCount).map(key => ({
                    year: key,
                    counts: countByMedium(finished.filter(book => book.finished.indexOf(key) === 0))
                }));
    }
    readonly property var months: {
        const result = [];

        for (let index = 1; index <= 12; index++) {
            const key = year + "-" + String(index).padStart(2, "0");

            result.push({
                key: key,
                name: Qt.formatDate(new Date(Number(year), index - 1, 1), "MMM"),
                future: key > month,
                counts: countByMedium(finished.filter(book => book.finished.indexOf(key) === 0))
            });
        }
        return result;
    }
    readonly property int daysInMonth: new Date(today.getFullYear(), today.getMonth() + 1, 0).getDate()
    readonly property var monthDays: {
        const result = {};

        finished.filter(book => book.finished.indexOf(month) === 0).forEach(book => {
            const day = Number(book.finished.slice(8, 10));

            (result[day] = result[day] || []).push(book.medium);
        });
        return Object.keys(result).map(day => ({
                    day: Number(day),
                    media: result[day]
                }));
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
                    medium: "other",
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
            else if (match[2] === "medium")
                book.medium = mediumOf(value);
            else if (value.length > 0)
                book[match[2]] = value;
        });

        books = Object.keys(byFile).map(key => byFile[key]);
        error = books.length === 0 ? "No book pages found in " + pagesDir : "";
    }

    function mediumOf(value) {
        const text = String(value || "").toLowerCase().replace(/[^a-z]/g, "");

        if (text.indexOf("audio") === 0)
            return "audio";
        if (text === "ebook" || text === "kindle" || text === "epub")
            return "ebook";
        if (["book", "paper", "physical", "print", "paperback", "hardcover"].indexOf(text) >= 0)
            return "book";
        return "other";
    }

    function countByMedium(list) {
        const counts = {
            audio: 0,
            ebook: 0,
            book: 0,
            other: 0
        };

        list.forEach(book => counts[book.medium] = (counts[book.medium] || 0) + 1);
        return counts;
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

    // Lists on top; they get whatever the stats leave and clip if a lot is in progress.
    Item {
        visible: rootBooksBlock.books.length > 0
        width: parent.width
        height: parent.height - rootBooksBlock.statsHeight
        clip: true

        Column {
            width: parent.width
            spacing: 3

            Text {
                text: rootBooksBlock.current.length > 0 && rootBooksBlock.current.every(book => book.medium === "audio") ? "Now listening" : "Now reading"
                color: rootBooksBlock.dt.secondaryTextColor
                font.pixelSize: rootBooksBlock.dt.metaPixelSize
                font.bold: true
            }

            Repeater {
                model: rootBooksBlock.current

                Column {
                    required property var modelData

                    width: parent.width
                    spacing: 1

                    Row {
                        width: parent.width
                        spacing: 8

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: rootBooksBlock.mediumIcons[modelData.medium] || rootBooksBlock.mediumIcons.other
                            color: rootBooksBlock.mediumColor(modelData.medium)
                            font.family: rootBooksBlock.iconFont
                            font.pixelSize: 20
                        }

                        Text {
                            width: parent.width - 30
                            text: modelData.title
                            color: rootBooksBlock.dt.primaryTextColor
                            font.pixelSize: 22
                            elide: Text.ElideRight
                        }
                    }

                    Text {
                        x: 30
                        width: parent.width - 30
                        text: modelData.author + (modelData.series ? " · " + rootBooksBlock.seriesLine(modelData, true) : "")
                        color: rootBooksBlock.dt.accentColor
                        font.pixelSize: rootBooksBlock.dt.metaPixelSize + 1
                        elide: Text.ElideRight
                    }
                }
            }

            Text {
                visible: rootBooksBlock.current.length === 0
                text: "Nothing in progress."
                color: rootBooksBlock.dt.primaryTextColor
                font.pixelSize: 20
            }

            SectionLabel {
                visible: rootBooksBlock.upNext.length > 0
                text: "Up next"
            }

            Repeater {
                model: rootBooksBlock.upNext

                BooksRow {
                    block: rootBooksBlock
                    required property var modelData

                    book: modelData
                    detail: rootBooksBlock.seriesLine(modelData, true)
                    detailWidth: 150
                }
            }

            SectionLabel {
                visible: rootBooksBlock.finished.length > 0
                text: "Finished lately"
            }

            Repeater {
                model: rootBooksBlock.finished.slice(0, rootBooksBlock.finishedLimit)

                BooksRow {
                    block: rootBooksBlock
                    required property var modelData

                    book: modelData
                    detail: rootBooksBlock.stars(modelData.rating) + "   " + Qt.formatDate(new Date(modelData.finished + "T12:00:00"), "dd MMM")
                    detailWidth: 120
                }
            }
        }
    }

    // Stats: years, this year's months, this month's days; one colour per medium.
    Column {
        visible: rootBooksBlock.showStats && rootBooksBlock.books.length > 0
        anchors.bottom: parent.bottom
        width: parent.width
        height: rootBooksBlock.statsHeight
        spacing: 8

        Rectangle {
            width: parent.width
            height: 1
            color: rootBooksBlock.dt.borderColor
            opacity: 0.6
        }

        Row {
            width: parent.width
            spacing: 14

            Repeater {
                model: rootBooksBlock.years

                Column {
                    required property var modelData

                    spacing: 2

                    BooksDonut {
                        theme: rootBooksBlock.theme
                        size: 58
                        counts: modelData.counts
                        colors: rootBooksBlock.mediumColors
                        label: String(rootBooksBlock.countByMediumTotal(modelData.counts))
                    }

                    Text {
                        width: 58
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData.year
                        color: rootBooksBlock.dt.secondaryTextColor
                        font.pixelSize: rootBooksBlock.dt.metaPixelSize
                    }
                }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - rootBooksBlock.years.length * 72

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignRight
                    text: rootBooksBlock.thisYear.length + " books"
                    color: rootBooksBlock.dt.primaryTextColor
                    font.pixelSize: 22
                    font.bold: true
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignRight
                    text: "finished in " + rootBooksBlock.year
                    color: rootBooksBlock.dt.secondaryTextColor
                    font.pixelSize: rootBooksBlock.dt.metaPixelSize
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignRight
                    textFormat: Text.StyledText
                    text: ["audio", "ebook", "book"].filter(key => rootBooksBlock.thisYearCounts[key] > 0).map(key => rootBooksBlock.thisYearCounts[key] + " <font face=\"" + rootBooksBlock.iconFont + "\" color=\"" + rootBooksBlock.mediumColor(key) + "\">" + rootBooksBlock.mediumIcons[key] + "</font>").join("   ")
                    color: rootBooksBlock.dt.secondaryTextColor
                    font.pixelSize: rootBooksBlock.dt.metaPixelSize
                }
            }
        }

        Text {
            text: rootBooksBlock.year + " · monthly"
            color: rootBooksBlock.dt.secondaryTextColor
            font.pixelSize: rootBooksBlock.dt.metaPixelSize
        }

        Grid {
            columns: 6
            columnSpacing: (parent.width - 6 * 36) / 5
            rowSpacing: 4

            Repeater {
                model: rootBooksBlock.months

                Column {
                    required property var modelData

                    spacing: 1

                    BooksDonut {
                        theme: rootBooksBlock.theme
                        size: 36
                        counts: modelData.counts
                        colors: rootBooksBlock.mediumColors
                        label: modelData.future ? "" : String(rootBooksBlock.countByMediumTotal(modelData.counts))
                        dim: modelData.future
                    }

                    Text {
                        width: 36
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData.name
                        color: modelData.key === rootBooksBlock.month ? rootBooksBlock.dt.accentColor : rootBooksBlock.dt.secondaryTextColor
                        font.pixelSize: 10
                    }
                }
            }
        }

        Text {
            text: Qt.formatDate(rootBooksBlock.today, "MMMM") + " · by day"
            color: rootBooksBlock.dt.secondaryTextColor
            font.pixelSize: rootBooksBlock.dt.metaPixelSize
        }

        // One tick per day, a dot per finishing day (bigger when more than one book).
        Item {
            id: dayLine

            width: parent.width
            height: 30

            readonly property real lineY: 8
            readonly property real step: (width - 12) / Math.max(1, rootBooksBlock.daysInMonth - 1)

            Rectangle {
                x: 6
                y: dayLine.lineY
                width: parent.width - 12
                height: 1
                color: rootBooksBlock.dt.borderColor
            }

            Repeater {
                model: rootBooksBlock.daysInMonth

                Rectangle {
                    required property int index

                    x: 6 + index * dayLine.step - 1
                    y: dayLine.lineY - 1
                    width: 3
                    height: 3
                    radius: 1.5
                    color: index + 1 === rootBooksBlock.today.getDate() ? rootBooksBlock.dt.accentColor : rootBooksBlock.dt.borderColor
                }
            }

            Repeater {
                model: rootBooksBlock.monthDays

                Rectangle {
                    required property var modelData

                    readonly property real dotSize: 10 + Math.min(3, modelData.media.length - 1) * 3

                    x: 6 + (modelData.day - 1) * dayLine.step - dotSize / 2
                    y: dayLine.lineY - dotSize / 2
                    width: dotSize
                    height: dotSize
                    radius: dotSize / 2
                    color: rootBooksBlock.mediumColor(modelData.media[0])
                }
            }

            Repeater {
                model: [1, 5, 10, 15, 20, 25, rootBooksBlock.daysInMonth]

                Text {
                    required property var modelData

                    x: 6 + (modelData - 1) * dayLine.step - width / 2
                    anchors.bottom: parent.bottom
                    text: modelData
                    color: rootBooksBlock.dt.secondaryTextColor
                    font.pixelSize: 10
                }
            }
        }

        // Legend.
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 18

            Repeater {
                model: [
                    {
                        key: "audio",
                        name: "Audiobook"
                    },
                    {
                        key: "ebook",
                        name: "E-book"
                    },
                    {
                        key: "book",
                        name: "Book"
                    }
                ]

                Row {
                    required property var modelData

                    spacing: 5

                    BooksMediumIcon {
                        block: rootBooksBlock
                        width: 16
                        medium: modelData.key
                    }

                    Text {
                        text: modelData.name
                        color: rootBooksBlock.dt.secondaryTextColor
                        font.pixelSize: rootBooksBlock.dt.metaPixelSize
                    }
                }
            }
        }
    }

    function countByMediumTotal(counts) {
        return Number(counts.audio || 0) + Number(counts.ebook || 0) + Number(counts.book || 0) + Number(counts.other || 0);
    }
}
