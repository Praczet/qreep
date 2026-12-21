import QtQuick
import QtTest
import "../modules/places"

TestCase {
    name: "PlacesNumbers"

    PlacesNumbers {
        id: numbers
    }

    function seconds(year, month, day, hour) {
        return new Date(year, month - 1, day, hour).getTime() / 1000;
    }

    function test_weeks_start_on_monday_and_end_now() {
        // Monday 21 December 2026.
        const year = numbers.year([seconds(2026, 12, 21, 0), seconds(2026, 12, 20, 23), seconds(2026, 12, 14, 1), seconds(2024, 1, 1, 0)], 53, new Date(2026, 11, 21, 12));

        compare([year.counts[52], year.counts[51], year.total, year.peak], [1, 2, 3, 2]);
        compare(Qt.formatDate(year.starts[52], "yyyy-MM-dd"), "2026-12-21");
    }

    function test_clock_changes_keep_the_week() {
        // Around the last Sundays of March and October.
        for (const [month, monday] of [[3, 30], [10, 26]]) {
            const year = numbers.year([seconds(2026, month, monday, 0), seconds(2026, month, monday - 1, 23)], 4, new Date(2026, month - 1, monday, 12));

            compare(year.counts, [0, 0, 1, 1]);
        }
    }

    function test_no_commits() {
        const year = numbers.year([], 53, new Date(2026, 11, 21));

        compare([year.total, year.peak], [0, 1]);
        verify(Math.abs(numbers.yearPoint(year.counts, year.peak, 10, 500, 100, 5, 1).y - 50) < 3);
    }

    function test_wave_stays_inside_and_alternates() {
        const counts = [0, 9, 9, 1, 0];

        for (let at = 0; at <= 4; at += 0.1) {
            const point = numbers.yearPoint(counts, 9, at, 500, 100, 5, 1);

            verify(point.x >= 5 && point.x <= 495.001 && point.y >= 4.999 && point.y <= 95.001);
        }
        compare(Math.round(numbers.yearPoint(counts, 9, 1, 500, 100, 5, 1).y), 95);
        compare(Math.round(numbers.yearPoint(counts, 9, 2, 500, 100, 5, 1).y), 5);
    }

    function test_months() {
        const year = numbers.year([], 6, new Date(2026, 11, 21));

        compare(numbers.months(year.starts).map(month => month.date.getMonth()), [11]);
    }

    function test_latest_projects() {
        const projects = ["a", "b", "c", "none"].map(id => ({ id: id, kind: "project" })).concat([{ id: "place", kind: "place" }]);
        const summaries = { a: { lastCommitTime: 5 }, b: { lastCommitTime: 9 }, c: { lastCommitTime: 0 }, place: { lastCommitTime: 99 } };

        compare(numbers.latestProjects(projects, summaries, 4).map(project => project.id), ["b", "a"]);
        compare(numbers.latestProjects(projects, summaries, 1).map(project => project.id), ["b"]);
    }

    function test_since() {
        const now = 1000 * 86400 * 1000;
        const ago = value => numbers.since(now / 1000 - value, now);

        compare(numbers.since(0, now), null);
        compare([ago(35 * 60).value, ago(35 * 60).unit], [35, "min"]);
        compare(ago(3600).unit, "hour");
        compare([ago(86400 * 27).value, ago(86400 * 27).unit], [27, "days"]);
        compare([ago(86400 * 240).value, ago(86400 * 240).unit], [8, "months"]);
    }

    function test_split_path() {
        compare(numbers.splitPath("docs/ai/CURRENT.md"), { name: "CURRENT.md", folder: "docs/ai" });
        compare(numbers.splitPath("README.md"), { name: "README.md", folder: "" });
        compare(numbers.splitPath("new-folder/"), { name: "new-folder/", folder: "" });
    }
}
