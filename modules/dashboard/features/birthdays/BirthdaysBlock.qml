import QtQuick
import Quickshell
import Quickshell.Io

// Upcoming birthdays from a Markdown file, read like next-birthday.nvim does:
// `## Name `YYYY-MM-DD`` is a person, a dated list item or deeper heading below
// belongs to that person and shows as `Name ~Person`. Placeholder years (xxxx, 0000,
// 1000, 1900) turn "something". Undated notes are never shown. Only birthdays within `days` appear,
// so a shared screen shows a short list, not the whole address book.
Item {
    id: rootBirthdaysBlock

    required property QtObject theme
    property var config: ({})

    readonly property QtObject dt: theme.modules.dashboard
    readonly property string path: expandHome(String(config.path || "~/Notes/docs/me-social.md"))
    readonly property int days: Number(config.days ?? 30)
    readonly property int limit: Number(config.limit ?? 6)
    readonly property bool showAge: config.showAge !== false

    property var people: []
    property string error: ""
    property date now: new Date()

    readonly property var upcoming: {
        const today = new Date(now.getFullYear(), now.getMonth(), now.getDate());

        return people.map(person => {
            let next = birthdayIn(person, today.getFullYear());

            if (next < today)
                next = birthdayIn(person, today.getFullYear() + 1);

            const age = next.getFullYear() - person.year;

            return {
                name: person.name + (person.parent ? " ~" + person.parent : ""),
                date: next,
                inDays: Math.round((next - today) / 86400000),
                // Older than anyone alive means the year is a placeholder.
                age: age <= 120 ? age : 0
            };
        }).filter(entry => entry.inDays <= days).sort((left, right) => left.inDays - right.inDays).slice(0, limit);
    }

    clip: true

    FileView {
        path: rootBirthdaysBlock.visible ? rootBirthdaysBlock.path : ""
        preload: true
        watchChanges: true
        printErrors: false

        onLoaded: rootBirthdaysBlock.load(text())
        onFileChanged: reload()
        onLoadFailed: rootBirthdaysBlock.error = "No birthday file at " + rootBirthdaysBlock.path
    }

    Timer {
        interval: 600000
        repeat: true
        running: rootBirthdaysBlock.visible
        onTriggered: rootBirthdaysBlock.now = new Date()
    }

    function expandHome(value) {
        return value.indexOf("~/") === 0 ? Quickshell.env("HOME") + value.slice(1) : value;
    }

    function load(text) {
        const result = [];
        let parentName = "";

        String(text || "").split("\n").forEach(line => {
            const heading = line.match(/^##\s+([^`]+)/);
            const match = line.match(/^\s*(?:#{2,}|[-*])\s+([^`]+?)\s*`(\d{4}|[xX]{4})-(\d{2})-(\d{2})`/);

            // An undated person still owns the entries below.
            if (heading)
                parentName = heading[1].trim();

            if (match)
                result.push({
                    name: match[1],
                    parent: heading ? "" : parentName,
                    year: Number(match[2]) || 0,
                    month: Number(match[3]),
                    day: Number(match[4])
                });
        });
        people = result;
        error = result.length === 0 ? "No `## Name `YYYY-MM-DD`` entries in " + path : "";
    }

    // 29 February falls on 1 March in other years; Date rolls it over by itself.
    function birthdayIn(person, year) {
        return new Date(year, person.month - 1, person.day);
    }

    function whenText(entry) {
        if (entry.inDays === 0)
            return "today";
        if (entry.inDays === 1)
            return "tomorrow";
        if (entry.inDays < 7)
            return Qt.formatDate(entry.date, "dddd");
        return "in " + entry.inDays + " days";
    }

    function detailText(entry) {
        return rootBirthdaysBlock.whenText(entry) + (showAge ? " · turns " + (entry.age > 0 ? entry.age : "something") : "");
    }

    readonly property var first: upcoming.length > 0 ? upcoming[0] : null
    readonly property var rest: upcoming.slice(1)
    readonly property real smallTileSize: 34
    // Small rows that fit above the timeline; the rest keep only their dot on it.
    readonly property int fittingRows: {
        const start = list.y + firstRow.height + list.spacing;
        const room = timeline.y - 6 - start + list.spacing;
        return Math.max(0, Math.floor(room / (smallTileSize * 1.1 + list.spacing)));
    }

    Row {
        id: header

        width: parent.width

        Text {
            width: parent.width / 2
            text: "Birthdays"
            color: rootBirthdaysBlock.dt.secondaryTextColor
            font.pixelSize: rootBirthdaysBlock.dt.metaPixelSize
            font.bold: true
        }

        Text {
            width: parent.width / 2
            horizontalAlignment: Text.AlignRight
            text: "next " + rootBirthdaysBlock.days + " days"
            color: rootBirthdaysBlock.dt.secondaryTextColor
            font.pixelSize: rootBirthdaysBlock.dt.metaPixelSize
        }
    }

    Text {
        visible: rootBirthdaysBlock.error.length > 0 || (rootBirthdaysBlock.people.length > 0 && !rootBirthdaysBlock.first)
        anchors.centerIn: parent
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: rootBirthdaysBlock.error.length > 0 ? rootBirthdaysBlock.error : "Nobody. Cake budget safe."
        color: rootBirthdaysBlock.dt.secondaryTextColor
        font.pixelSize: rootBirthdaysBlock.dt.bodyPixelSize
    }

    Column {
        id: list

        visible: !!rootBirthdaysBlock.first
        anchors.top: header.bottom
        anchors.topMargin: 14
        width: parent.width
        spacing: 10

        // The nearest one gets the big page.
        Row {
            id: firstRow

            spacing: 18

            BirthdaysDateTile {
                theme: rootBirthdaysBlock.theme
                day: rootBirthdaysBlock.first ? rootBirthdaysBlock.first.date : new Date()
                highlight: !!rootBirthdaysBlock.first && rootBirthdaysBlock.first.inDays <= 1
                size: 72
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Text {
                    width: rootBirthdaysBlock.width - 90
                    text: rootBirthdaysBlock.first ? (rootBirthdaysBlock.first.inDays === 0 ? "🎂 " : "") + rootBirthdaysBlock.first.name : ""
                    color: rootBirthdaysBlock.dt.primaryTextColor
                    font.pixelSize: 26
                    elide: Text.ElideRight
                }

                Text {
                    text: rootBirthdaysBlock.first ? rootBirthdaysBlock.detailText(rootBirthdaysBlock.first) : ""
                    color: rootBirthdaysBlock.dt.accentColor
                    font.pixelSize: rootBirthdaysBlock.dt.bodyPixelSize
                }
            }
        }

        Repeater {
            model: rootBirthdaysBlock.rest.slice(0, rootBirthdaysBlock.fittingRows)

            Row {
                id: personRow

                required property var modelData

                x: 14
                width: parent.width - 14
                spacing: 14

                BirthdaysDateTile {
                    theme: rootBirthdaysBlock.theme
                    day: personRow.modelData.date
                    highlight: personRow.modelData.inDays <= 1
                    size: rootBirthdaysBlock.smallTileSize
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: personRow.width - rootBirthdaysBlock.smallTileSize - personRow.spacing * 2 - 160
                    text: (personRow.modelData.inDays === 0 ? "🎂 " : "") + personRow.modelData.name
                    color: rootBirthdaysBlock.dt.primaryTextColor
                    font.pixelSize: rootBirthdaysBlock.dt.bodyPixelSize + 1
                    elide: Text.ElideRight
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 160
                    horizontalAlignment: Text.AlignRight
                    text: rootBirthdaysBlock.detailText(personRow.modelData)
                    color: rootBirthdaysBlock.dt.secondaryTextColor
                    font.pixelSize: rootBirthdaysBlock.dt.metaPixelSize
                }
            }
        }
    }

    // The window as a line: today on the left, one dot per birthday, a tick each week.
    Item {
        id: timeline

        anchors.bottom: parent.bottom
        width: parent.width
        height: 30
        visible: rootBirthdaysBlock.people.length > 0

        readonly property real lineY: 8

        Rectangle {
            y: timeline.lineY
            width: parent.width
            height: 2
            radius: 1
            color: rootBirthdaysBlock.dt.borderColor
            opacity: 0.6
        }

        Repeater {
            model: Math.floor(rootBirthdaysBlock.days / 7) + 1

            Rectangle {
                required property int index

                x: index * 7 / rootBirthdaysBlock.days * (timeline.width - 2)
                y: timeline.lineY - 3
                width: 2
                height: 8
                color: rootBirthdaysBlock.dt.borderColor
            }
        }

        Repeater {
            model: rootBirthdaysBlock.upcoming

            Rectangle {
                required property var modelData

                x: modelData.inDays / rootBirthdaysBlock.days * (timeline.width - width)
                y: timeline.lineY + 1 - height / 2
                width: 12
                height: 12
                radius: 6
                color: rootBirthdaysBlock.dt.accentColor
                border.width: 2
                border.color: rootBirthdaysBlock.theme.surface
            }
        }

        Text {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            text: "today"
            color: rootBirthdaysBlock.dt.secondaryTextColor
            font.pixelSize: 10
        }

        Text {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            text: Qt.formatDate(new Date(rootBirthdaysBlock.now.getTime() + rootBirthdaysBlock.days * 86400000), "d MMM")
            color: rootBirthdaysBlock.dt.secondaryTextColor
            font.pixelSize: 10
        }
    }
}
