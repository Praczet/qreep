import QtQuick
import QtTest
import "../modules/bar/features/workspaces"

TestCase {
    id: testCase

    name: "WorkspaceSignals"

    Component {
        id: maker

        WorkspaceSignals {}
    }

    property var signals
    readonly property var kitty: ({ address: "0x55a0", title: "build", workspace: { name: "vite" } })

    function init() {
        signals = maker.createObject(testCase);
    }

    function report(extra) {
        return JSON.stringify(Object.assign({ workspace: "vite", level: "error", title: "EOS", message: "Unexpected token", file: "a.ts:4" }, extra));
    }

    function test_bell_marks_until_seen() {
        signals.ring("55a0");
        compare(signals.forWorkspace("vite", [kitty]).level, "warning");
        compare(signals.forWorkspace("vite", [kitty]).alerts[0].message, "build");
        signals.clearSeen([kitty], ["1"]);
        compare(signals.forWorkspace("vite", [kitty]).level, "warning");
        signals.clearSeen([kitty], ["vite"]);
        compare(signals.forWorkspace("vite", [kitty]).level, "");
    }

    function test_closed_window_takes_its_bell_along() {
        signals.ring("55a0");
        signals.forgetWindow("55a0");
        compare(signals.forWorkspace("vite", [kitty]).level, "");
    }

    function test_error_beats_bell_and_survives_a_visit() {
        signals.ring("55a0");
        verify(signals.setReport("/r/eos.json", report()));
        signals.clearSeen([kitty], ["vite"]);
        const attention = signals.forWorkspace("vite", [kitty]);
        compare(attention.level, "error");
        compare(attention.alerts.length, 1);
        compare(attention.alerts[0].title, "EOS");
        compare(attention.alerts[0].file, "a.ts:4");
        compare(signals.forWorkspace("1", []).level, "");
        signals.dropReport("/r/eos.json");
        compare(signals.forWorkspace("vite", [kitty]).level, "");
    }

    function test_bad_report_replaces_the_old_one() {
        verify(signals.setReport("/r/eos.json", report()));
        for (const text of ["", "{", "null", report({ level: "fine" }), report({ workspace: "" })])
            verify(!signals.setReport("/r/eos.json", text), text);
        compare(signals.forWorkspace("vite", []).level, "");
    }

    function test_since_is_when_the_trouble_began() {
        signals.setReport("/r/eos.json", report(), 1000);
        signals.setReport("/r/eos.json", report({ message: "still broken" }), 2000);
        compare(signals.forWorkspace("vite", []).problem.since, 1000);
        compare(signals.forWorkspace("vite", []).problem.message, "still broken");
        signals.setReport("/r/new.json", report({ title: "NEW" }), 1500);
        compare(signals.forWorkspace("vite", []).problem.title, "NEW");
        compare(signals.errors().map(error => error.title), ["NEW", "EOS"]);
        signals.dropReport("/r/new.json");
        signals.dropReport("/r/eos.json");
        compare(signals.forWorkspace("vite", []).problem, null);
        signals.setReport("/r/eos.json", report(), 3000);
        compare(signals.forWorkspace("vite", []).problem.since, 3000);
    }

    function test_dead_writer() {
        signals.setReport("/r/a.json", report({ pid: 41 }));
        signals.setReport("/r/b.json", report({ pid: "x" }));
        compare(signals.reportPids(), [41]);
        signals.dropReportsOf([41]);
        compare(Object.keys(signals.reports), ["/r/b.json"]);
    }

    function test_text_is_one_short_plain_line() {
        compare(signals.cleanText(" a\n  <b>x "), "a <b>x");
        compare(signals.cleanText("y".repeat(500)).length, signals.maxTextLength);
        compare(signals.cleanText(undefined), "");
    }
}
