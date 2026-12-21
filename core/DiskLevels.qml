import QtQuick

// When a disk counts as nearly full, and when to say so again. No Quickshell in
// here, so qmltestrunner can load it: tests/tst_disk_levels.qml.
QtObject {
    property real warningPercent: 5
    property real criticalPercent: 2
    // Freed space must clear the limit by this much before the level drops, so a disk
    // hovering on the line does not nag.
    property real marginPercent: 0.5
    property real repeatAfterMs: 24 * 3600 * 1000

    // Free share of what you may use; df keeps root's reserve out of both numbers.
    function freePercent(disk) {
        const usable = disk ? disk.usedBytes + disk.freeBytes : 0;

        return usable > 0 ? disk.freeBytes / usable * 100 : NaN;
    }

    function level(percent, previous) {
        if (!Number.isFinite(percent))
            return previous || "";
        if (percent < criticalPercent + (previous === "critical" ? marginPercent : 0))
            return "critical";
        if (percent < warningPercent + (previous ? marginPercent : 0))
            return "warning";
        return "";
    }

    // Worse than last time, or still bad a day later.
    function shouldTell(next, previous, toldAt, now) {
        if (next === "")
            return false;
        if (previous === "" || (next === "critical" && previous === "warning"))
            return true;
        return now - toldAt >= repeatAfterMs;
    }
}
