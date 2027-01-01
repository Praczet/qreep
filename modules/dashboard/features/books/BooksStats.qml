import QtQuick
import "BooksMedia.js" as Media

// Finished books by medium: per year, per month of this year and per day of this month. On the
// dashboard one under the other; `wide` puts them side by side, for the foot of Platen's shelf.
Item {
    id: rootBooksStats

    required property QtObject theme
    // Each with its `medium` and `history`: every time it was finished, as { date, medium }. A date can be only a year.
    property var books: []
    property int yearCount: 3
    property bool wide: false
    property date today: new Date()
    property var mediumColors: ({
            audio: theme.primary,
            ebook: theme.tertiary,
            book: theme.successColor,
            other: dt.secondaryTextColor
        })

    readonly property QtObject dt: theme.modules.dashboard
    // What BooksMediumIcon asks its block for.
    readonly property var mediumIcons: Media.icons
    readonly property string iconFont: theme.iconFontFamily
    readonly property int smallPixelSize: wide ? 13 : 10
    readonly property int textPixelSize: wide ? 14 : dt.metaPixelSize

    readonly property var finished: books.reduce((all, book) => all.concat(book.history.map(time => ({
                        medium: Media.mediumOf(time.medium || book.medium),
                        finished: time.date
                    }))), [])
    readonly property string year: Qt.formatDate(today, "yyyy")
    readonly property string month: Qt.formatDate(today, "yyyy-MM")
    readonly property var thisYearCounts: countIn(year)
    // The last few years that have any finished book, oldest first.
    readonly property var years: Array.from(new Set(finished.map(book => book.finished.slice(0, 4)))).sort().slice(-yearCount).map(key => ({
                year: key,
                counts: countIn(key)
            }))
    readonly property var months: {
        const result = [];

        for (let index = 1; index <= 12; index++) {
            const key = year + "-" + String(index).padStart(2, "0");

            result.push({
                key: key,
                name: Qt.formatDate(new Date(Number(year), index - 1, 1), "MMM"),
                future: key > month,
                counts: countIn(key)
            });
        }
        return result;
    }
    readonly property int daysInMonth: new Date(today.getFullYear(), today.getMonth() + 1, 0).getDate()
    readonly property var monthDays: {
        const result = {};

        finished.filter(book => book.finished.startsWith(month + "-")).forEach(book => {
            const day = Number(book.finished.slice(8, 10));

            (result[day] = result[day] || []).push(book.medium);
        });
        return Object.keys(result).map(day => ({
                    day: Number(day),
                    media: result[day]
                }));
    }

    // Books finished in "2026" or "2026-12", by medium.
    function countIn(period): var {
        const counts = {
            audio: 0,
            ebook: 0,
            book: 0,
            other: 0
        };

        finished.filter(book => book.finished.startsWith(period)).forEach(book => counts[book.medium]++);
        return counts;
    }

    function total(counts): int {
        return counts.audio + counts.ebook + counts.book + counts.other;
    }

    function mediumColor(medium): color {
        return mediumColors[medium] || mediumColors.other;
    }

    Rectangle {
        width: parent.width
        height: 1
        visible: !rootBooksStats.wide
        color: rootBooksStats.dt.borderColor
        opacity: 0.6
    }

    Row {
        id: yearPart

        y: rootBooksStats.wide ? 0 : 9
        width: rootBooksStats.wide ? rootBooksStats.years.length * (donutSize + spacing) + 130 : parent.width
        spacing: 14

        readonly property int donutSize: rootBooksStats.wide ? 78 : 58

        Repeater {
            model: rootBooksStats.years

            Column {
                required property var modelData

                spacing: 2

                BooksDonut {
                    theme: rootBooksStats.theme
                    size: yearPart.donutSize
                    counts: modelData.counts
                    colors: rootBooksStats.mediumColors
                    label: String(rootBooksStats.total(modelData.counts))
                }

                Text {
                    width: yearPart.donutSize
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData.year
                    color: rootBooksStats.dt.secondaryTextColor
                    font.pixelSize: rootBooksStats.textPixelSize
                }
            }
        }

        Column {
            readonly property int side: rootBooksStats.wide ? Text.AlignLeft : Text.AlignRight

            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - rootBooksStats.years.length * (yearPart.donutSize + yearPart.spacing)

            Text {
                width: parent.width
                horizontalAlignment: parent.side
                text: rootBooksStats.total(rootBooksStats.thisYearCounts) + " books"
                color: rootBooksStats.dt.primaryTextColor
                font.pixelSize: 22
                font.bold: true
            }

            Text {
                width: parent.width
                horizontalAlignment: parent.side
                text: "finished in " + rootBooksStats.year
                color: rootBooksStats.dt.secondaryTextColor
                font.pixelSize: rootBooksStats.textPixelSize
            }

            Text {
                width: parent.width
                horizontalAlignment: parent.side
                textFormat: Text.StyledText
                text: ["audio", "ebook", "book"].filter(key => rootBooksStats.thisYearCounts[key] > 0).map(key => rootBooksStats.thisYearCounts[key] + " <font face=\"" + rootBooksStats.iconFont + "\" color=\"" + rootBooksStats.mediumColor(key) + "\">" + rootBooksStats.mediumIcons[key] + "</font>").join("   ")
                color: rootBooksStats.dt.secondaryTextColor
                font.pixelSize: rootBooksStats.textPixelSize
            }
        }
    }

    Column {
        id: monthPart

        readonly property int donutSize: rootBooksStats.wide ? 44 : 36

        x: rootBooksStats.wide ? yearPart.width + 36 : 0
        y: rootBooksStats.wide ? 0 : yearPart.y + yearPart.height + 8
        width: rootBooksStats.wide ? 12 * donutSize + 11 * 10 : parent.width
        spacing: rootBooksStats.wide ? 14 : 8

        Text {
            text: rootBooksStats.year + " · monthly"
            color: rootBooksStats.dt.secondaryTextColor
            font.pixelSize: rootBooksStats.textPixelSize
        }

        Grid {
            columns: rootBooksStats.wide ? 12 : 6
            columnSpacing: (parent.width - columns * monthPart.donutSize) / (columns - 1)
            rowSpacing: 4

            Repeater {
                model: rootBooksStats.months

                Column {
                    required property var modelData

                    spacing: rootBooksStats.wide ? 4 : 1

                    BooksDonut {
                        theme: rootBooksStats.theme
                        size: monthPart.donutSize
                        counts: modelData.counts
                        colors: rootBooksStats.mediumColors
                        label: modelData.future ? "" : String(rootBooksStats.total(modelData.counts))
                        dim: modelData.future
                    }

                    Text {
                        width: monthPart.donutSize
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData.name
                        color: modelData.key === rootBooksStats.month ? rootBooksStats.dt.accentColor : rootBooksStats.dt.secondaryTextColor
                        font.pixelSize: rootBooksStats.smallPixelSize
                    }
                }
            }
        }
    }

    Column {
        x: rootBooksStats.wide ? monthPart.x + monthPart.width + 40 : 0
        y: rootBooksStats.wide ? 0 : monthPart.y + monthPart.height + 8
        width: parent.width - x
        // Days closer together than this are only noise.
        visible: width > 260
        spacing: rootBooksStats.wide ? 14 : 8

        Text {
            text: Qt.formatDate(rootBooksStats.today, "MMMM") + " · by day"
            color: rootBooksStats.dt.secondaryTextColor
            font.pixelSize: rootBooksStats.textPixelSize
        }

        // One tick per day, a dot per finishing day (bigger when more than one book).
        Item {
            id: dayLine

            width: parent.width
            height: rootBooksStats.wide ? 34 : 30

            readonly property real lineY: 8
            readonly property real step: (width - 12) / Math.max(1, rootBooksStats.daysInMonth - 1)

            Rectangle {
                x: 6
                y: dayLine.lineY
                width: parent.width - 12
                height: 1
                color: rootBooksStats.dt.borderColor
            }

            Repeater {
                model: rootBooksStats.daysInMonth

                Rectangle {
                    required property int index

                    x: 6 + index * dayLine.step - 1
                    y: dayLine.lineY - 1
                    width: 3
                    height: 3
                    radius: 1.5
                    color: index + 1 === rootBooksStats.today.getDate() ? rootBooksStats.dt.accentColor : rootBooksStats.dt.borderColor
                }
            }

            Repeater {
                model: rootBooksStats.monthDays

                Rectangle {
                    required property var modelData

                    readonly property real dotSize: 10 + Math.min(3, modelData.media.length - 1) * 3

                    x: 6 + (modelData.day - 1) * dayLine.step - dotSize / 2
                    y: dayLine.lineY - dotSize / 2
                    width: dotSize
                    height: dotSize
                    radius: dotSize / 2
                    color: rootBooksStats.mediumColor(modelData.media[0])
                }
            }

            Repeater {
                model: [1, 5, 10, 15, 20, 25, rootBooksStats.daysInMonth]

                Text {
                    required property var modelData

                    x: 6 + (modelData - 1) * dayLine.step - width / 2
                    anchors.bottom: parent.bottom
                    text: modelData
                    color: rootBooksStats.dt.secondaryTextColor
                    font.pixelSize: rootBooksStats.smallPixelSize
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
                        block: rootBooksStats
                        width: 16
                        medium: modelData.key
                    }

                    Text {
                        text: modelData.name
                        color: rootBooksStats.dt.secondaryTextColor
                        font.pixelSize: rootBooksStats.textPixelSize
                    }
                }
            }
        }
    }
}
