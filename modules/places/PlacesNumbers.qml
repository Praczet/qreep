import QtQuick

// The arithmetic of the project page. No Quickshell in here, so
// tests/tst_places_numbers.qml can load it.
QtObject {
    id: rootPlacesNumbers

    // Commits per week for `count` weeks, the last one being the current week.
    // stamps: seconds. now: a Date.
    function year(stamps, count, now) {
        const today = new Date(now.getFullYear(), now.getMonth(), now.getDate());
        const mondayOffset = (today.getDay() + 6) % 7;
        // Calendar days, not milliseconds: two days a year are not 24 hours long.
        const starts = Array.from({ length: count }, (_, week) => new Date(today.getFullYear(), today.getMonth(), today.getDate() - mondayOffset - (count - 1 - week) * 7));
        const counts = new Array(count).fill(0);

        for (const stamp of stamps) {
            const week = Math.floor((stamp * 1000 - starts[0].getTime() + 2 * 3600 * 1000) / (7 * 24 * 3600 * 1000));
            // The guess above can be an hour off around a clock change.
            const exact = [week - 1, week, week + 1].find(index => index >= 0 && index < count && stamp * 1000 >= starts[index].getTime() && (index === count - 1 || stamp * 1000 < starts[index + 1].getTime()));

            if (exact !== undefined)
                counts[exact]++;
        }

        return {
            counts: counts,
            starts: starts,
            total: counts.reduce((sum, value) => sum + value, 0),
            peak: Math.max(1, ...counts)
        };
    }

    // The weeks where a new month starts: [{ week, date }].
    function months(starts) {
        return starts.map((date, week) => ({ week: week, date: date })).filter(entry => entry.week > 0 && entry.date.getMonth() !== starts[entry.week - 1].getMonth());
    }

    // The `limit` projects with the newest last commit.
    function latestProjects(projects, summaries, limit) {
        return projects.filter(project => project.kind === "project" && summaries[project.id]?.lastCommitTime > 0).sort((left, right) => summaries[right.id].lastCommitTime - summaries[left.id].lastCommitTime).slice(0, limit);
    }

    // How far the wave swings in a week, 0..1. A quiet week still ripples a little, and
    // the square root keeps one mad week from flattening the rest of the year.
    function swing(count, peak) {
        return 0.05 + 0.95 * Math.sqrt(count / peak);
    }

    // One swing per week, up and down in turn: { x, y } at week `at` (may be between two).
    function yearPoint(counts, peak, at, width, height, margin, swell) {
        const left = Math.max(0, Math.min(counts.length - 1, Math.floor(at)));
        const right = Math.min(counts.length - 1, left + 1);
        const blend = (1 - Math.cos((at - left) * Math.PI)) / 2;
        const size = swing(counts[left], peak) * (1 - blend) + swing(counts[right], peak) * blend;

        return {
            x: margin + (counts.length > 1 ? at / (counts.length - 1) : 0.5) * (width - 2 * margin),
            y: height / 2 - Math.cos(at * Math.PI) * size * swell * (height / 2 - margin)
        };
    }

    // { value, unit } since a time in seconds, or null without one.
    function since(seconds, now) {
        if (!seconds)
            return null;

        const minutes = Math.max(0, Math.floor((now / 1000 - seconds) / 60));
        const pick = (value, unit) => ({ value: value, unit: value === 1 ? unit : unit + "s" });

        if (minutes < 60)
            return { value: minutes, unit: "min" };
        if (minutes < 60 * 24)
            return pick(Math.floor(minutes / 60), "hour");
        if (minutes < 60 * 24 * 60)
            return pick(Math.floor(minutes / 60 / 24), "day");
        return pick(Math.floor(minutes / 60 / 24 / 30), "month");
    }

    // "docs/ai/CURRENT.md" -> its name and where it lives.
    function splitPath(path) {
        const at = path.replace(/\/$/, "").lastIndexOf("/");
        return { name: path.slice(at + 1), folder: path.slice(0, Math.max(0, at)) };
    }
}
