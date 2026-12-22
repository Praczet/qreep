import QtQuick
import QtTest
import "../modules/backup"

TestCase {
    name: "BackupText"

    BackupText {
        id: wording
    }

    function at(text) {
        return new Date(text).getTime() / 1000;
    }

    function facts(values) {
        return Object.assign({ now: at("2026-12-22T15:00:00"), running: { state: "idle" }, schedule: { backupRunning: false }, last: { end: at("2026-12-22T08:42:00") } }, values);
    }

    function test_age_counts_calendar_days() {
        const now = at("2026-12-22T00:30:00");

        compare(wording.age(at("2026-12-22T00:10:00"), now), "today");
        compare(wording.age(at("2026-12-21T23:50:00"), now), "yesterday");
        compare(wording.age(at("2026-12-18T12:00:00"), now), "4 days ago");
        compare(wording.age(null, now), "never");
    }

    function test_when_says_tonight_for_small_hours() {
        const now = at("2026-12-22T15:00:00");

        compare(wording.when(at("2026-12-23T00:08:00"), now), "tonight 00:08");
        compare(wording.when(at("2026-12-23T09:00:00"), now), "tomorrow 09:00");
        compare(wording.when(at("2026-12-22T18:00:00"), now), "today 18:00");
    }

    function test_bytes_and_duration() {
        compare(wording.bytes(1161190648), "1.2 GB");
        compare(wording.bytes(35238818703), "35 GB");
        compare(wording.bytes(0), "");
        compare(wording.duration(217.8), "4 min");
        compare(wording.duration(30), "under a minute");
        compare(wording.duration(3900), "1 h 5 min");
    }

    function test_verdict() {
        compare(wording.verdict(null, 172800), "unknown");
        compare(wording.verdict(facts({}), 172800), "safe");
        compare(wording.verdict(facts({ now: at("2026-12-25T15:00:00") }), 172800), "stale");
        compare(wording.verdict(facts({ running: { state: "failed" } }), 172800), "failed");
        compare(wording.verdict(facts({ schedule: { backupRunning: true } }), 172800), "running");
        compare(wording.verdict(facts({ last: null }), 172800), "unknown");
    }

    function test_keep() {
        compare(wording.keep([["daily", 7], ["weekly", 4]]), "7 daily, 4 weekly");
    }
}
