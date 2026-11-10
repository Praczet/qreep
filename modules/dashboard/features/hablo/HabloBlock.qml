import QtQuick
import Quickshell
import Quickshell.Io

// Q-Hablo on the dashboard: the streak and a small activity grid on the left,
// today's reminder word on the right. It reads only the summary Hablo publishes
// (~/.cache/qreep/hablo/state.json), the same file Mox reads, and never the game.
Item {
    id: rootHabloBlock

    required property QtObject theme
    property var config: ({})

    readonly property QtObject dt: theme.modules.dashboard
    readonly property QtObject ht: theme.modules.hablo
    property var summary: null
    property string error: ""

    readonly property string statePath: Quickshell.env("HOME") + "/.cache/qreep/hablo/state.json"
    readonly property int weeks: Number(config.weeks || 16)
    readonly property int cell: Number(config.cellSize || 16)
    readonly property var days: summary && summary.recentDays ? summary.recentDays : ({})
    readonly property string today: Qt.formatDate(new Date(), "yyyy-MM-dd")
    readonly property bool playedToday: !!summary && summary.lastPlayedDay === today
    // The file is not rewritten at midnight; older than yesterday, the streak is gone.
    readonly property int streak: {
        if (!summary)
            return 0;

        const yesterday = Qt.formatDate(new Date(Date.now() - 86400000), "yyyy-MM-dd");

        return summary.lastPlayedDay === today || summary.lastPlayedDay === yesterday ? summary.streak : 0;
    }
    readonly property var word: summary ? summary.reminderWord : null
    readonly property var reasonLabels: ({
            "most-missed": "le plus raté",
            "never-played": "jamais joué",
            "least-played": "peu vu"
        })

    clip: true

    // Every dashboard card holds every block type; only the visible one reads.
    readonly property FileView stateFile: FileView {
        path: rootHabloBlock.visible ? rootHabloBlock.statePath : ""
        preload: true
        watchChanges: true
        printErrors: false

        onLoaded: rootHabloBlock.load(text())
        onFileChanged: reload()
        onLoadFailed: rootHabloBlock.error = "Hablo has not written its summary yet."
    }

    function load(text) {
        try {
            summary = JSON.parse(text);
            error = "";
        } catch (problem) {
            error = "Hablo's summary is unreadable.";
        }
    }

    function dayAt(offset) {
        const start = new Date();
        const sinceMonday = (start.getDay() + 6) % 7;

        start.setHours(12, 0, 0, 0);
        start.setDate(start.getDate() - sinceMonday - (weeks - 1) * 7 + offset);
        return start;
    }

    function shade(count) {
        if (!count)
            return Qt.rgba(dt.borderColor.r, dt.borderColor.g, dt.borderColor.b, 0.22);

        const strength = count >= 50 ? 1 : count >= 25 ? 0.75 : count >= 10 ? 0.5 : 0.3;

        return Qt.rgba(dt.accentColor.r, dt.accentColor.g, dt.accentColor.b, strength);
    }

    Text {
        visible: rootHabloBlock.error.length > 0 && !rootHabloBlock.summary
        anchors.centerIn: parent
        text: rootHabloBlock.error
        color: rootHabloBlock.dt.secondaryTextColor
        font.pixelSize: rootHabloBlock.dt.bodyPixelSize
    }

    Row {
        visible: !!rootHabloBlock.summary
        anchors.fill: parent
        spacing: 24

        // Left: the streak, today, and the grid.
        Column {
            width: (parent.width - parent.spacing) / 2
            spacing: 10

            Text {
                text: "Q-Hablo · " + (rootHabloBlock.summary ? rootHabloBlock.summary.languageName : "")
                color: rootHabloBlock.dt.secondaryTextColor
                font.pixelSize: rootHabloBlock.dt.metaPixelSize
                font.bold: true
            }

            Row {
                spacing: 18

                Column {
                    Text {
                        text: "🔥 " + rootHabloBlock.streak
                        color: rootHabloBlock.dt.primaryTextColor
                        font.pixelSize: 30
                    }

                    Text {
                        text: "jours de suite"
                        color: rootHabloBlock.dt.secondaryTextColor
                        font.pixelSize: rootHabloBlock.dt.metaPixelSize
                    }
                }

                Column {
                    anchors.bottom: parent.bottom

                    Text {
                        text: rootHabloBlock.playedToday ? String(rootHabloBlock.summary.answersToday) : "—"
                        color: rootHabloBlock.playedToday ? rootHabloBlock.dt.primaryTextColor : rootHabloBlock.dt.secondaryTextColor
                        font.pixelSize: 30
                    }

                    Text {
                        text: rootHabloBlock.playedToday ? "réponses aujourd'hui" : "pas encore joué aujourd'hui"
                        color: rootHabloBlock.playedToday ? rootHabloBlock.dt.secondaryTextColor : rootHabloBlock.ht.nearColor
                        font.pixelSize: rootHabloBlock.dt.metaPixelSize
                    }
                }
            }

            // A few months, Monday on top, like the Carnet's grid.
            Grid {
                rows: 7
                flow: Grid.TopToBottom
                spacing: 4

                Repeater {
                    model: rootHabloBlock.weeks * 7

                    Rectangle {
                        required property int index
                        readonly property date day: rootHabloBlock.dayAt(index)
                        readonly property string key: Qt.formatDate(day, "yyyy-MM-dd")

                        width: rootHabloBlock.cell
                        height: rootHabloBlock.cell
                        radius: 4
                        opacity: key > rootHabloBlock.today ? 0 : 1
                        color: rootHabloBlock.shade(rootHabloBlock.days[key])
                        border.width: key === rootHabloBlock.today ? 1 : 0
                        border.color: rootHabloBlock.dt.primaryTextColor
                    }
                }
            }
        }

        // Right: the word Mox would bring up today.
        Column {
            width: (parent.width - parent.spacing) / 2
            spacing: 8

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: rootHabloBlock.word ? "Mot à revoir · " + (rootHabloBlock.reasonLabels[rootHabloBlock.word.reason] || "") : "Mot à revoir"
                color: rootHabloBlock.dt.secondaryTextColor
                font.pixelSize: rootHabloBlock.dt.metaPixelSize
                font.bold: true
            }

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: rootHabloBlock.word ? rootHabloBlock.word.word : "—"
                color: rootHabloBlock.dt.primaryTextColor
                font.pixelSize: 34
                font.letterSpacing: 2
                elide: Text.ElideRight
            }

            // Only when the card has one; generated cards do not, yet.
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                visible: !!rootHabloBlock.word && !!rootHabloBlock.word.pronunciation
                text: rootHabloBlock.word && rootHabloBlock.word.pronunciation ? rootHabloBlock.word.pronunciation : ""
                color: rootHabloBlock.dt.secondaryTextColor
                font.pixelSize: rootHabloBlock.dt.bodyPixelSize + 2
            }

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                visible: !!rootHabloBlock.word && rootHabloBlock.word.pos.length > 0
                text: rootHabloBlock.word ? rootHabloBlock.word.pos : ""
                color: rootHabloBlock.dt.accentColor
                font.pixelSize: rootHabloBlock.dt.bodyPixelSize
            }

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: rootHabloBlock.word ? rootHabloBlock.word.definition : ""
                color: rootHabloBlock.dt.primaryTextColor
                font.pixelSize: rootHabloBlock.dt.bodyPixelSize + 2
                wrapMode: Text.WordWrap
                maximumLineCount: 3
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: rootHabloBlock.word && rootHabloBlock.word.english ? rootHabloBlock.word.english : ""
                color: rootHabloBlock.dt.secondaryTextColor
                font.pixelSize: rootHabloBlock.dt.bodyPixelSize
                font.italic: true
            }

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                visible: !!rootHabloBlock.word && rootHabloBlock.word.attempts > 0
                text: rootHabloBlock.word ? rootHabloBlock.word.exact + " / " + rootHabloBlock.word.attempts + " du premier coup" : ""
                color: rootHabloBlock.dt.secondaryTextColor
                font.pixelSize: rootHabloBlock.dt.metaPixelSize
            }
        }
    }
}
