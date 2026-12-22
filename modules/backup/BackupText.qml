import QtQuick

// The card's wording. No Quickshell in here, so qmltestrunner can load it:
// tests/tst_backup_text.qml.
QtObject {
    // Midnights between two epoch seconds, so 23:50 to 00:10 is one day.
    function calendarDays(from, to) {
        const midnight = seconds => {
            const date = new Date(seconds * 1000);
            return new Date(date.getFullYear(), date.getMonth(), date.getDate()).getTime();
        };

        return Math.round((midnight(to) - midnight(from)) / 86400000);
    }

    // "today", "yesterday", "3 days ago": the age a backup is judged by.
    function age(then, now) {
        if (!then)
            return "never";

        const days = calendarDays(then, now);

        if (days <= 0)
            return "today";
        return days === 1 ? "yesterday" : days + " days ago";
    }

    // "tonight 00:08", "tomorrow 08:30", "Mon 28 Dec".
    function when(then, now) {
        if (!then)
            return "not planned";

        const at = new Date(then * 1000);
        const clock = Qt.formatTime(at, "HH:mm");
        const days = calendarDays(now, then);

        if (days < 0)
            return Qt.formatDate(at, "ddd d MMM");
        if (days === 0)
            return "today " + clock;
        if (days === 1 && at.getHours() < 5)
            return "tonight " + clock;
        if (days === 1)
            return "tomorrow " + clock;
        return Qt.formatDate(at, "ddd d MMM");
    }

    function bytes(value) {
        let size = Number(value || 0);
        const units = ["B", "KB", "MB", "GB", "TB"];
        let unit = 0;

        if (!(size > 0))
            return "";
        while (size >= 1000 && unit < units.length - 1) {
            size /= 1000;
            unit++;
        }
        return (size >= 10 || unit === 0 ? Math.round(size) : size.toFixed(1)) + " " + units[unit];
    }

    function duration(seconds) {
        const minutes = Math.round(Number(seconds || 0) / 60);

        if (!(seconds > 0))
            return "";
        if (seconds < 60)
            return "under a minute";
        if (minutes < 60)
            return minutes + " min";
        return Math.floor(minutes / 60) + " h " + (minutes % 60) + " min";
    }

    // "safe" | "stale" | "failed" | "running" | "unknown": one word for the whole state.
    function verdict(facts, staleAfter) {
        if (!facts)
            return "unknown";
        if (facts.running.state === "running" || facts.schedule.backupRunning)
            return "running";
        if (facts.running.state === "failed")
            return "failed";
        if (!facts.last || !facts.last.end)
            return "unknown";
        return facts.now - facts.last.end > staleAfter ? "stale" : "safe";
    }

    function keep(rules) {
        return rules.map(rule => rule[1] + " " + rule[0]).join(", ");
    }
}
