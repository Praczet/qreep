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

    function test_todo_data() {
        return [
            { tag: "journal", title: "EOS", text: "start", reference: "journals/2026_12_31.md", shown: "EOS: start", where: "31 Dec" },
            { tag: "page", title: "Paladin of Souls", text: "", reference: "pages/The Curse of Chalion.md", shown: "Paladin of Souls", where: "The Curse of Chalion" },
            { tag: "link", title: "EOS", text: "start ten tasks", reference: "pages/a.md", path: "/a/b.md", shown: "EOS: start ten tasks", where: "a", file: "b.md" },
            { tag: "namespace", title: "a", text: "", reference: "pages/Projects___EOS.md", shown: "a", where: "Projects/EOS" }
        ];
    }

    function test_todo(data) {
        const found = resumeText.todo(data, new Date(2027, 0, 5));

        compare(found.text, data.shown);
        compare(found.where, data.where);
        compare(found.file, data.file || "");
    }

    function test_due_data() {
        return [
            { tag: "today", kind: "scheduled", days: 0, time: "09:00", text: "today 09:00", tone: "waiting" },
            { tag: "missed", kind: "scheduled", days: -2, time: "09:00", text: "since Sunday", tone: "error" },
            { tag: "long ago", kind: "scheduled", days: -20, time: "", text: "since 16 Dec", tone: "error" },
            { tag: "tomorrow", kind: "deadline", days: 1, time: "", text: "due tomorrow", tone: "dim" },
            { tag: "overdue", kind: "deadline", days: -1, time: "12:00", text: "was due yesterday", tone: "error" },
            { tag: "far", kind: "deadline", days: 30, time: "", text: "due 4 Feb", tone: "dim" }
        ];
    }

    // Today is Tuesday, 5 January 2027.
    function test_due(data) {
        const found = resumeText.todo(Object.assign({ title: "a", text: "", reference: "pages/a.md" }, data, { text: "" }), new Date(2027, 0, 5));

        compare(found.where, data.text);
        compare(found.tone, data.tone);
    }

    function test_due_summary() {
        compare(resumeText.dueSummary([{ days: -2 }, { days: -1 }, { days: 0 }]), "2 late, 1 for today");
        compare(resumeText.dueSummary([{ days: 0 }]), "1 for today");
    }

    function test_nothing_to_say() {
        compare(resumeText.lines(project({}), 0).length, 0);
    }
}
