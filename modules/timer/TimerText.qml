import QtQuick

// Reads and writes timer durations. No Quickshell in here, so qmltestrunner can
// load it: see tests/tst_timer_text.qml.
QtObject {
    id: rootTimerText

    function parseDuration(input) {
        const value = String(input || "").toLowerCase().replace(/\s+/g, "");

        if (value.length === 0)
            return -1;

        if (/^\d+$/.test(value))
            return Math.max(0, parseInt(value, 10) * 60);

        let total = 0;
        let index = 0;
        const token = /(\d+)([hms])/g;
        let match = token.exec(value);

        while (match) {
            if (match.index !== index)
                return -1;

            const amount = parseInt(match[1], 10);
            switch (match[2]) {
            case "h":
                total += amount * 3600;
                break;
            case "m":
                total += amount * 60;
                break;
            case "s":
                total += amount;
                break;
            }

            index = token.lastIndex;
            match = token.exec(value);
        }

        return index === value.length ? total : -1;
    }

    function parseFinishAt(input) {
        const value = String(input || "").trim();
        const match = /^(\d{1,2}):(\d{2})$/.exec(value);

        if (!match)
            return -1;

        const hours = parseInt(match[1], 10);
        const minutes = parseInt(match[2], 10);

        if (hours < 0 || hours > 23 || minutes < 0 || minutes > 59)
            return -1;

        const now = new Date();
        const target = new Date(now.getTime());
        target.setHours(hours, minutes, 0, 0);

        if (target.getTime() <= now.getTime())
            target.setDate(target.getDate() + 1);

        return target.getTime();
    }

    function formatSeconds(totalSeconds) {
        const total = Math.max(0, Math.floor(totalSeconds));
        const hours = Math.floor(total / 3600);
        const minutes = Math.floor((total % 3600) / 60);
        const seconds = total % 60;

        if (hours > 0)
            return pad2(hours) + ":" + pad2(minutes) + ":" + pad2(seconds);

        return pad2(minutes) + ":" + pad2(seconds);
    }

    function pad2(value) {
        return String(value).padStart(2, "0");
    }
}
