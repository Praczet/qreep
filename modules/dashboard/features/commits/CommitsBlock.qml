import QtQuick
import Quickshell
import Quickshell.Io

// Your commits across every repo under the configured roots: a heatmap of the
// last weeks, this week / streak / total, and the busiest projects of the last
// 30 days split into work and personal. Each repo is asked only for commits by
// its own configured user.name, so forks full of other people's work stay quiet.
// It runs git log once per opening of the dashboard and writes nothing.
Item {
    id: rootCommitsBlock

    required property QtObject theme
    property var config: ({})

    readonly property QtObject dt: theme.modules.dashboard
    readonly property int weeks: Number(config.weeks || 26)
    readonly property var roots: (config.roots || ["~/Development"]).map(root => expandHome(String(root)))
    readonly property var workPaths: config.workPaths || ["work/"]
    readonly property int topLimit: Number(config.topLimit ?? 3)
    readonly property color workColor: theme.tertiary
    readonly property color personalColor: theme.primary

    property var days: ({})
    property var recent: []
    property int total: 0
    property bool loaded: false
    property string error: ""
    readonly property string todayKey: Qt.formatDate(new Date(), "yyyy-MM-dd")

    clip: true

    // Every card holds every block type; only the visible one scans.
    Process {
        running: rootCommitsBlock.visible
        command: ["sh", "-c", "weeks=$1; shift; for root in \"$@\"; do [ -d \"$root\" ] || continue; find \"$root\" -maxdepth 5 \\( -path '*/Android/Sdk' -o -name node_modules \\) -prune -o -name .git -print 2>/dev/null | while IFS= read -r git; do repo=${git%/.git}; name=$(git -C \"$repo\" config user.name) || continue; git -C \"$repo\" log --branches --since=\"$weeks weeks ago\" --author=\"$name\" --format=\"%ct\" 2>/dev/null | sed \"s|\\$|\t${repo#\"$root\"/}|\"; done; done", "sh", String(rootCommitsBlock.weeks)].concat(rootCommitsBlock.roots)

        stdout: StdioCollector {
            onStreamFinished: rootCommitsBlock.load(text)
        }
    }

    function expandHome(path) {
        return path.indexOf("~/") === 0 ? Quickshell.env("HOME") + path.slice(1) : path;
    }

    function load(text) {
        const perDay = {};
        const perRepo = {};
        const since = Date.now() - 30 * 86400000;
        let count = 0;

        String(text || "").split("\n").forEach(line => {
            const tab = line.indexOf("\t");
            const seconds = Number(line.slice(0, tab));

            if (tab < 0 || !seconds)
                return;

            const repo = line.slice(tab + 1);
            const key = Qt.formatDate(new Date(seconds * 1000), "yyyy-MM-dd");

            perDay[key] = (perDay[key] || 0) + 1;
            count++;
            if (seconds * 1000 >= since)
                perRepo[repo] = (perRepo[repo] || 0) + 1;
        });

        days = perDay;
        total = count;
        recent = Object.keys(perRepo).map(repo => ({
                    repo: repo,
                    name: repo.split("/").pop(),
                    count: perRepo[repo],
                    work: workPaths.some(prefix => repo.indexOf(prefix) === 0)
                })).sort((left, right) => right.count - left.count);
        loaded = true;
        error = count === 0 ? "No commits of yours in the last " + weeks + " weeks. Suspiciously restful." : "";
    }

    function keyDaysAgo(offset) {
        return Qt.formatDate(new Date(Date.now() - offset * 86400000), "yyyy-MM-dd");
    }

    // Days in a row with a commit, ending today (or yesterday, if today is still young).
    readonly property int streak: {
        let start = days[todayKey] ? 0 : 1;
        let count = 0;

        while (days[keyDaysAgo(start + count)])
            count++;
        return count;
    }
    readonly property int thisWeek: {
        const sinceMonday = (new Date().getDay() + 6) % 7;
        let count = 0;

        for (let offset = 0; offset <= sinceMonday; offset++)
            count += days[keyDaysAgo(offset)] || 0;
        return count;
    }
    readonly property int busiest: Object.keys(days).reduce((most, key) => Math.max(most, days[key]), 1)
    readonly property var topProjects: recent.slice(0, topLimit)
    readonly property int topMost: topProjects.length > 0 ? topProjects[0].count : 1
    readonly property int recentWork: recent.filter(entry => entry.work).reduce((sum, entry) => sum + entry.count, 0)
    readonly property int recentTotal: recent.reduce((sum, entry) => sum + entry.count, 0)

    function dayAt(offset) {
        const start = new Date();
        const sinceMonday = (start.getDay() + 6) % 7;

        start.setHours(12, 0, 0, 0);
        start.setDate(start.getDate() - sinceMonday - (weeks - 1) * 7 + offset);
        return start;
    }

    // Quarter steps of the busiest day, so one huge day does not flatten the rest.
    function shade(count) {
        if (!count)
            return Qt.rgba(dt.borderColor.r, dt.borderColor.g, dt.borderColor.b, 0.22);

        const ratio = Math.sqrt(count / busiest);
        const strength = ratio > 0.75 ? 1 : ratio > 0.5 ? 0.75 : ratio > 0.25 ? 0.5 : 0.3;

        return Qt.rgba(dt.accentColor.r, dt.accentColor.g, dt.accentColor.b, strength);
    }

    Text {
        visible: !rootCommitsBlock.loaded || rootCommitsBlock.error.length > 0
        anchors.centerIn: parent
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: rootCommitsBlock.loaded ? rootCommitsBlock.error : "Counting commits…"
        color: rootCommitsBlock.dt.secondaryTextColor
        font.pixelSize: rootCommitsBlock.dt.bodyPixelSize
    }

    Column {
        visible: rootCommitsBlock.loaded && rootCommitsBlock.total > 0
        anchors.fill: parent
        spacing: 8

        Row {
            width: parent.width

            Text {
                width: parent.width / 2
                text: "Commits"
                color: rootCommitsBlock.dt.secondaryTextColor
                font.pixelSize: rootCommitsBlock.dt.metaPixelSize
                font.bold: true
            }

            Text {
                width: parent.width / 2
                horizontalAlignment: Text.AlignRight
                text: "last " + rootCommitsBlock.weeks + " weeks"
                color: rootCommitsBlock.dt.secondaryTextColor
                font.pixelSize: rootCommitsBlock.dt.metaPixelSize
            }
        }

        Row {
            width: parent.width

            Repeater {
                model: [
                    {
                        value: rootCommitsBlock.thisWeek,
                        label: "this week"
                    },
                    {
                        value: rootCommitsBlock.streak,
                        label: rootCommitsBlock.streak === 1 ? "day streak" : "days streak"
                    },
                    {
                        value: rootCommitsBlock.total,
                        label: "in total"
                    }
                ]

                Column {
                    required property var modelData

                    width: parent.width / 3

                    Text {
                        text: modelData.value
                        color: rootCommitsBlock.dt.primaryTextColor
                        font.pixelSize: 24
                    }

                    Text {
                        text: modelData.label
                        color: rootCommitsBlock.dt.secondaryTextColor
                        font.pixelSize: rootCommitsBlock.dt.metaPixelSize
                    }
                }
            }
        }

        // Weeks left to right, Monday on top, like the Hablo grid.
        Grid {
            id: grid

            readonly property real gap: 3
            readonly property real cell: Math.floor((rootCommitsBlock.width - gap * (rootCommitsBlock.weeks - 1)) / rootCommitsBlock.weeks)

            rows: 7
            flow: Grid.TopToBottom
            spacing: gap

            Repeater {
                model: rootCommitsBlock.weeks * 7

                Rectangle {
                    required property int index
                    readonly property string key: Qt.formatDate(rootCommitsBlock.dayAt(index), "yyyy-MM-dd")

                    width: grid.cell
                    height: grid.cell
                    radius: 3
                    opacity: key > rootCommitsBlock.todayKey ? 0 : 1
                    color: rootCommitsBlock.shade(rootCommitsBlock.days[key])
                    border.width: key === rootCommitsBlock.todayKey ? 1 : 0
                    border.color: rootCommitsBlock.dt.primaryTextColor
                }
            }
        }

        Row {
            width: parent.width

            Text {
                width: parent.width / 2
                text: "Last 30 days"
                color: rootCommitsBlock.dt.secondaryTextColor
                font.pixelSize: rootCommitsBlock.dt.metaPixelSize
                font.bold: true
            }

            Text {
                width: parent.width / 2
                horizontalAlignment: Text.AlignRight
                textFormat: Text.StyledText
                text: "<font color=\"" + rootCommitsBlock.workColor + "\">work " + rootCommitsBlock.recentWork + "</font> · <font color=\"" + rootCommitsBlock.personalColor + "\">personal " + (rootCommitsBlock.recentTotal - rootCommitsBlock.recentWork) + "</font>"
                color: rootCommitsBlock.dt.secondaryTextColor
                font.pixelSize: rootCommitsBlock.dt.metaPixelSize
            }
        }

        Repeater {
            model: rootCommitsBlock.topProjects

            Row {
                id: projectRow

                required property var modelData

                width: parent.width
                spacing: 10

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 110
                    text: projectRow.modelData.name
                    color: rootCommitsBlock.dt.primaryTextColor
                    font.pixelSize: rootCommitsBlock.dt.bodyPixelSize
                    elide: Text.ElideRight
                }

                Item {
                    anchors.verticalCenter: parent.verticalCenter
                    width: projectRow.width - 110 - 50 - 20
                    height: 8

                    Rectangle {
                        width: Math.max(4, parent.width * projectRow.modelData.count / rootCommitsBlock.topMost)
                        height: parent.height
                        radius: 4
                        color: projectRow.modelData.work ? rootCommitsBlock.workColor : rootCommitsBlock.personalColor
                        opacity: 0.85
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 50
                    horizontalAlignment: Text.AlignRight
                    text: projectRow.modelData.count
                    color: rootCommitsBlock.dt.secondaryTextColor
                    font.pixelSize: rootCommitsBlock.dt.metaPixelSize
                }
            }
        }
    }
}
