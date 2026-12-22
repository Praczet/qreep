import QtQuick

// The Borg pill's hover card: how long since the last backup, the last four weeks as
// beads in the Backup page's colours, each target with its own last run, and what runs
// next. The facts come from tools/backup/backup.py (local files and the journal only,
// never borg); the pill keeps the last ones so the card is not empty while they load.
Column {
    id: rootBorgTooltip

    required property QtObject bt
    required property QtObject backupTheme
    required property QtObject service
    // backup.py overview, or null before the first read.
    property var facts: null
    property real now: Date.now() / 1000

    readonly property bool running: service.backupIsRunning()
    readonly property var last: facts ? facts.last : null
    readonly property var history: facts && Array.isArray(facts.history) ? facts.history : []
    readonly property var profiles: facts && Array.isArray(facts.profiles) ? facts.profiles : []
    readonly property var schedule: facts ? facts.schedule : null
    readonly property real ageDays: last && last.end ? (now - last.end) / 86400 : -1

    spacing: 12
    width: bt.tooltipCardWidth

    // --- how long since -------------------------------------------------------------
    Column {
        width: parent.width
        spacing: 3

        Text {
            text: rootBorgTooltip.running ? "Backing up" : rootBorgTooltip.last ? rootBorgTooltip.agoText(rootBorgTooltip.last.end) : rootBorgTooltip.facts ? "No backup found" : "Reading…"
            color: rootBorgTooltip.running ? rootBorgTooltip.bt.tooltipRunningColor : rootBorgTooltip.ageDays > 2 ? rootBorgTooltip.bt.tooltipLateColor : rootBorgTooltip.bt.tooltipTextColor
            font.pixelSize: rootBorgTooltip.bt.tooltipNumberPixelSize
            font.weight: Font.Light
        }

        Text {
            width: parent.width
            text: rootBorgTooltip.running ? rootBorgTooltip.runningLine() : rootBorgTooltip.lastLine()
            textFormat: Text.PlainText
            visible: text.length > 0
            color: rootBorgTooltip.bt.tooltipDimColor
            font.pixelSize: rootBorgTooltip.bt.tooltipBodyPixelSize
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
        }

        // A warning is a file borg skipped (changed while read, or unreadable).
        Text {
            readonly property int skipped: rootBorgTooltip.last ? Number(rootBorgTooltip.last.warnings || 0) : 0

            visible: !rootBorgTooltip.running && skipped > 0
            text: skipped + (skipped === 1 ? " file was" : " files were") + " skipped; the Doctor names them"
            color: rootBorgTooltip.bt.tooltipLateColor
            font.pixelSize: rootBorgTooltip.bt.tooltipSmallPixelSize + 1
        }
    }

    // --- the last four weeks ---------------------------------------------------------
    Column {
        visible: rootBorgTooltip.history.length > 0
        width: parent.width
        spacing: 7

        // The gaps share out what the beads leave of the card's width, keeping 3 px at the
        // right for today's ring, so four weeks always fit whatever the width.
        Row {
            readonly property int count: Math.max(1, rootBorgTooltip.history.length)

            x: 3
            spacing: Math.max(1, Math.min(rootBorgTooltip.bt.tooltipBeadGap, (parent.width - 6 - count * rootBorgTooltip.bt.tooltipBeadSize) / Math.max(1, count - 1)))

            Repeater {
                model: rootBorgTooltip.history

                Rectangle {
                    required property var modelData
                    required property int index

                    readonly property bool today: index === rootBorgTooltip.history.length - 1
                    readonly property bool empty: modelData.result === "none"
                    readonly property bool hollow: modelData.result === "skipped"

                    anchors.verticalCenter: parent.verticalCenter
                    width: rootBorgTooltip.bt.tooltipBeadSize
                    height: width
                    radius: width / 2
                    color: empty || hollow ? "transparent" : rootBorgTooltip.backupTheme.dayColor(modelData)
                    border.width: empty ? 1 : hollow ? 1.5 : 0
                    border.color: empty ? rootBorgTooltip.bt.tooltipFaintColor : rootBorgTooltip.backupTheme.dayColor(modelData)
                    opacity: empty ? 0.6 : 1

                    // Today wears a ring, so the row reads left to right into now.
                    Rectangle {
                        visible: parent.today
                        anchors.centerIn: parent
                        width: parent.width + 5
                        height: width
                        radius: width / 2
                        color: "transparent"
                        border.width: 1
                        border.color: rootBorgTooltip.bt.tooltipDimColor
                    }
                }
            }
        }

        Text {
            text: "four weeks, today on the right"
            color: rootBorgTooltip.bt.tooltipFaintColor
            font.pixelSize: rootBorgTooltip.bt.tooltipSmallPixelSize
        }
    }

    // --- each target --------------------------------------------------------------------
    Column {
        visible: rootBorgTooltip.profiles.length > 0
        width: parent.width
        spacing: 5

        Repeater {
            model: rootBorgTooltip.profiles

            Item {
                id: target

                required property var modelData

                width: parent.width
                height: 18

                Rectangle {
                    id: targetDot

                    anchors.verticalCenter: parent.verticalCenter
                    width: 8
                    height: 8
                    radius: 4
                    color: rootBorgTooltip.backupTheme.dayColor({ "result": "done", "profile": target.modelData.id })
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: targetDot.right
                    anchors.leftMargin: 9
                    text: target.modelData.name + (target.modelData.active ? "  ·  now" : "")
                    textFormat: Text.PlainText
                    color: rootBorgTooltip.bt.tooltipTextColor
                    font.pixelSize: rootBorgTooltip.bt.tooltipBodyPixelSize
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    text: (target.modelData.last ? rootBorgTooltip.agoText(target.modelData.last) : "never") + (target.modelData.reachable ? "" : "  ·  away")
                    textFormat: Text.PlainText
                    color: target.modelData.reachable ? rootBorgTooltip.bt.tooltipDimColor : rootBorgTooltip.bt.tooltipFaintColor
                    font.pixelSize: rootBorgTooltip.bt.tooltipSmallPixelSize + 1
                }
            }
        }
    }

    // --- what runs next ----------------------------------------------------------------
    Text {
        width: parent.width
        visible: text.length > 0
        text: rootBorgTooltip.nextLine()
        textFormat: Text.PlainText
        color: rootBorgTooltip.bt.tooltipDimColor
        font.pixelSize: rootBorgTooltip.bt.tooltipSmallPixelSize + 1
        wrapMode: Text.Wrap
    }

    Text {
        text: "Click: status and Back up now"
        color: rootBorgTooltip.bt.tooltipFaintColor
        font.pixelSize: rootBorgTooltip.bt.tooltipSmallPixelSize
    }

    // --- wording ------------------------------------------------------------------------
    function agoText(ts) {
        const seconds = Math.max(0, now - Number(ts));

        if (seconds < 90)
            return "just now";
        if (seconds < 90 * 60)
            return Math.round(seconds / 60) + " min ago";
        if (seconds < 36 * 3600)
            return Math.round(seconds / 3600) + " h ago";
        return Math.round(seconds / 86400) + " days ago";
    }

    // "08:39", "yesterday 08:39", or "20 Dec": the day only when it is not today.
    function whenText(ts) {
        const then = new Date(Number(ts) * 1000);
        const today = new Date(now * 1000);
        const yesterday = new Date(today.getFullYear(), today.getMonth(), today.getDate() - 1);
        const tomorrow = new Date(today.getFullYear(), today.getMonth(), today.getDate() + 1);

        if (then.toDateString() === today.toDateString())
            return Qt.formatTime(then, "HH:mm");
        if (then.toDateString() === yesterday.toDateString())
            return "yesterday " + Qt.formatTime(then, "HH:mm");
        if (then.toDateString() === tomorrow.toDateString())
            return "tomorrow " + Qt.formatTime(then, "HH:mm");
        return Qt.formatDate(then, "d MMM");
    }

    function sizeText(bytes) {
        const units = ["B", "KB", "MB", "GB", "TB"];
        let value = Number(bytes);
        let unit = 0;

        while (value >= 1000 && unit < units.length - 1) {
            value /= 1000;
            unit++;
        }
        return (value >= 10 || unit === 0 ? Math.round(value) : value.toFixed(1)) + " " + units[unit];
    }

    function durationText(seconds) {
        const total = Math.round(Number(seconds));

        return total < 60 ? total + " s" : Math.floor(total / 60) + " min " + (total % 60 > 0 ? total % 60 + " s" : "");
    }

    function profileName(id) {
        for (const profile of profiles) {
            if (profile.id === id)
                return profile.name;
        }
        return id;
    }

    function lastLine() {
        if (!last)
            return facts ? "" : service.summary;
        const bits = [profileName(last.profile), whenText(last.end)];

        if (last.duration)
            bits.push(durationText(last.duration).trim());
        if (last.added)
            bits.push(sizeText(last.added) + " new");
        return bits.join("  ·  ");
    }

    function runningLine() {
        const bits = [];

        if (service.backupProfile.length > 0)
            bits.push("to " + profileName(service.backupProfile));
        if (service.backupFiles > 0)
            bits.push(service.backupFiles.toLocaleString(Qt.locale(), "f", 0) + " files");
        if (service.backupOriginalSize > 0)
            bits.push(sizeText(service.backupOriginalSize) + " read");
        return bits.join("  ·  ");
    }

    function nextLine() {
        if (!schedule)
            return "";
        const bits = [];

        if (schedule.backup && schedule.backup.next)
            bits.push("Next backup " + whenText(schedule.backup.next));
        if (schedule.check && schedule.check.next)
            bits.push("check " + whenText(schedule.check.next));
        return bits.join("  ·  ");
    }
}
