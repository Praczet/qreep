import QtQuick
import QtTest
import "../modules/resume"

TestCase {
    name: "ResumeText"

    ResumeText {
        id: resumeText
    }

    function project(values) {
        return Object.assign({ quest: null, sessions: [], changed: [], changedCount: 0, ahead: 0, commit: "", committedAt: 0 }, values);
    }

    function test_duration_data() {
        return [
            { tag: "minutes", seconds: 47 * 60, text: "47 min" },
            { tag: "round hour", seconds: 2 * 3600, text: "2 h" },
            { tag: "hour and minutes", seconds: 72 * 60, text: "1 h 12 min" },
            { tag: "a day", seconds: 26 * 3600, text: "a day" },
            { tag: "days", seconds: 3 * 86400, text: "3 days" }
        ];
    }

    function test_duration(data) {
        compare(resumeText.duration(data.seconds), data.text);
    }

    function test_ago_data() {
        return [
            { tag: "now", seconds: 20, text: "just now" },
            { tag: "minutes", seconds: 59 * 60, text: "59 min ago" },
            { tag: "hours", seconds: 3 * 3600, text: "3 h ago" },
            { tag: "a day", seconds: 30 * 3600, text: "yesterday" },
            { tag: "days", seconds: 75 * 3600, text: "3 days ago" }
        ];
    }

    function test_ago(data) {
        compare(resumeText.ago(data.seconds), data.text);
    }

    function test_waiting_claude_comes_first() {
        const lines = resumeText.lines(project({
            quest: { title: "Login", step: "Write tests", status: "active" },
            sessions: [{ name: "fix", status: "idle", since: 400 }]
        }), 1000);

        compare(lines[0].text, "Claude waits for you, 10 min ago · fix");
        compare(lines[0].tone, "waiting");
        compare(lines[1].text, "Login: Write tests");
    }

    function test_changes_name_files_and_count_the_rest() {
        const lines = resumeText.lines(project({ changed: ["src/a.ts", "new/"], changedCount: 5, ahead: 1 }), 0);

        compare(lines[0].text, "5 uncommitted: a.ts, new +3");
        compare(lines[1].text, "1 commit not pushed");
    }

    function test_nothing_to_say() {
        compare(resumeText.lines(project({}), 0).length, 0);
    }
}
