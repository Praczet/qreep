import QtQuick
import Quickshell
import Quickshell.Io

// Timed changes, from ~/.config/qreep/schedule.json (watched). Each task runs
// should -> can -> doing -> done (see ScheduleTask.qml); this file reads the
// config, watches the clock, decides what is due, and runs actions.
//
// Due: a task's latest occurrence (today at `at`, or yesterday if that has not
// come yet) is newer than its lastDoneAt. A task seen for the first time is
// stamped done-as-of-now, so saving the config never fires anything by itself. So a missed 22:00 still runs when the
// laptop wakes at 23:30. Tasks sharing a `group` (night/day) replace each
// other: only the one whose time came most recently may run, so starting at
// 08:40 runs "day" and never last night's "night".
Scope {
    id: rootSchedule

    required property QtObject theme

    readonly property string configPath: Quickshell.env("HOME") + "/.config/qreep/schedule.json"
    readonly property string stateDir: Quickshell.env("HOME") + "/.cache/qreep/schedule"
    readonly property int defaultCanTimeoutSeconds: 90

    property var tasks: []
    property string configError: ""
    property bool stateDirReady: false

    readonly property bool allLoaded: tasks.length > 0 && tasks.every(task => task.loaded)

    readonly property Component taskComponent: Component {
        ScheduleTask {}
    }

    readonly property FileView configFile: FileView {
        path: rootSchedule.configPath
        preload: true
        watchChanges: true

        onFileChanged: reload()
        onLoaded: rootSchedule.applyConfig(text())
        onLoadFailed: error => {
            // No file means no schedule, not a problem.
            rootSchedule.configError = error === FileViewError.FileNotFound ? "" : "schedule.json: " + FileViewError.toString(error);
            rootSchedule.applyConfig("{\"tasks\": []}");
        }
    }

    // setText does not create folders; this does, once.
    readonly property Process stateDirMaker: Process {
        command: ["mkdir", "-p", rootSchedule.stateDir]
        running: true
        onExited: {
            rootSchedule.stateDirReady = true;
            rootSchedule.evaluate();
        }
    }

    readonly property Process launcher: Process {
        workingDirectory: Quickshell.env("HOME")
    }

    // A minute is the resolution of `at`; a check every 15 s is plenty.
    readonly property Timer clock: Timer {
        interval: 15000
        repeat: true
        running: rootSchedule.tasks.length > 0
        onTriggered: rootSchedule.evaluate()
    }

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-schedule"

        function list(): string {
            return rootSchedule.listText();
        }

        function state(id: string): string {
            const task = rootSchedule.task(id);

            return task ? JSON.stringify(task.describe()) : "no task " + id;
        }

        // Start a task now, whatever the time. For trying a routine at 15:00.
        function run(id: string): string {
            const task = rootSchedule.task(id);

            return task ? task.start(new Date().toISOString()) : "no task " + id;
        }

        // Open the gate of a task waiting at Can-I.
        function allow(id: string): string {
            const task = rootSchedule.task(id);

            return task ? task.allow() : "no task " + id;
        }
    }

    function task(id) {
        return tasks.find(candidate => candidate.id === String(id)) || null;
    }

    function applyConfig(text) {
        let payload;

        try {
            payload = JSON.parse(String(text || "").trim() || "{\"tasks\": []}");
        } catch (error) {
            configError = "schedule.json is not JSON: " + error.message;
            return;
        }

        const raw = Array.isArray(payload.tasks) ? payload.tasks : [];
        const specs = [];
        const problems = [];

        for (const spec of raw) {
            const problem = validate(spec, specs);

            if (problem.length > 0)
                problems.push(problem);
            else
                specs.push(spec);
        }

        configError = problems.join("; ");

        // A task in the middle of a run keeps going on its old spec; the rest
        // are rebuilt from the file.
        const kept = tasks.filter(existing => existing.busy);
        for (const existing of tasks) {
            if (!existing.busy)
                existing.destroy();
        }

        const next = kept.slice();
        for (const spec of specs) {
            if (next.some(existing => existing.id === spec.id))
                continue;
            next.push(taskComponent.createObject(rootSchedule, {
                spec: spec,
                controller: rootSchedule,
                statePath: stateDir + "/" + spec.id + ".json"
            }));
        }
        tasks = next;
    }

    function validate(spec, accepted) {
        if (!spec || typeof spec !== "object")
            return "a task is not an object";

        const id = String(spec.id || "");

        if (!/^[a-z0-9][a-z0-9-]*$/.test(id))
            return "task id \"" + id + "\" must be lowercase letters, digits and dashes";
        if (accepted.some(other => other.id === id))
            return id + ": id used twice";
        if (minutesOf(spec.at) < 0)
            return id + ": at must be HH:MM";
        if (!commandFor(spec.do))
            return id + ": do needs a non-empty exec or ipc array";
        return "";
    }

    function minutesOf(at) {
        const match = /^(\d{1,2}):(\d{2})$/.exec(String(at || ""));

        if (!match || Number(match[1]) > 23 || Number(match[2]) > 59)
            return -1;
        return Number(match[1]) * 60 + Number(match[2]);
    }

    // The latest moment `at` has happened: today, or yesterday if not yet.
    function latestOccurrence(task, now) {
        const minutes = minutesOf(task.spec.at);
        const when = new Date(now.getFullYear(), now.getMonth(), now.getDate(), Math.floor(minutes / 60), minutes % 60, 0, 0);

        if (when > now)
            when.setDate(when.getDate() - 1);
        return when;
    }

    function nextOccurrence(task, now) {
        const when = latestOccurrence(task, now);

        when.setDate(when.getDate() + 1);
        return when;
    }

    function isDue(task, now) {
        const last = task.lastDoneAt.length > 0 ? new Date(task.lastDoneAt) : new Date(0);

        return latestOccurrence(task, now) > last;
    }

    function taskLoaded() {
        evaluate();
    }

    // Is another task in the same group the one whose time came last?
    function replaced(task, now) {
        const group = String(task.spec.group || "");

        if (group.length === 0)
            return false;
        return tasks.some(other => other !== task && String(other.spec.group || "") === group && latestOccurrence(other, now) > latestOccurrence(task, now));
    }

    function evaluate() {
        if (!stateDirReady || !allLoaded)
            return;

        for (const fresh of tasks.filter(candidate => candidate.needsSeed)) {
            fresh.needsSeed = false;
            fresh.write();
        }

        const now = new Date();
        const newestInGroup = {};

        for (const candidate of tasks) {
            const group = String(candidate.spec.group || "");

            if (group.length === 0)
                continue;

            const current = newestInGroup[group];

            if (!current || latestOccurrence(candidate, now) > latestOccurrence(current, now))
                newestInGroup[group] = candidate;
        }

        for (const candidate of tasks) {
            const group = String(candidate.spec.group || "");

            if (candidate.busy || !isDue(candidate, now))
                continue;
            if (group.length > 0 && newestInGroup[group] !== candidate)
                continue;
            if (group.length > 0 && tasks.some(other => other !== candidate && other.busy && String(other.spec.group || "") === group))
                continue;
            candidate.start(latestOccurrence(candidate, now).toISOString());
        }
    }

    // A task's spec reaches it through a `var` property, which turns nested
    // arrays into Qt lists: list-like, but not Array.isArray. Accept both.
    function listOf(value) {
        if (!value || typeof value === "string" || typeof value.length !== "number" || value.length === 0)
            return null;
        return Array.from(value, part => String(part));
    }

    // The same two words as Orbit: exec (argv, ~/ expanded) or ipc (this Qreep).
    function commandFor(action) {
        if (!action || typeof action !== "object")
            return null;

        const exec = listOf(action.exec);

        if (exec)
            return exec.map(text => text === "~" || text.startsWith("~/") ? Quickshell.env("HOME") + text.slice(1) : text);

        const ipc = listOf(action.ipc);

        if (ipc)
            return ["quickshell", "ipc", "--pid", String(Quickshell.processId), "call"].concat(ipc);
        return null;
    }

    function runAction(action) {
        const command = commandFor(action);

        if (!command)
            return false;
        launcher.command = command;
        launcher.startDetached();
        return true;
    }

    function listText() {
        if (tasks.length === 0)
            return configError.length > 0 ? "no tasks: " + configError : "no tasks (" + configPath + ")";

        const now = new Date();
        const lines = tasks.map(candidate => {
            const next = nextOccurrence(candidate, now);

            return candidate.id + "  " + candidate.spec.at
                + (candidate.spec.group ? "  group=" + candidate.spec.group : "")
                + "  step=" + candidate.step
                + (candidate.gated ? "  gated" : "")
                + "  last=" + (candidate.lastDoneAt || "-")
                + "  next=" + Qt.formatDateTime(isDue(candidate, now) && !replaced(candidate, now) ? latestOccurrence(candidate, now) : next, "ddd HH:mm");
        });

        return lines.join("\n") + (configError.length > 0 ? "\nproblems: " + configError : "");
    }
}
