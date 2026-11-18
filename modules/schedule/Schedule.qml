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
    readonly property int defaultDoTimeoutSeconds: 30

    property var tasks: []
    property string configError: ""
    // The file as last read. Edits start from this, not from the task objects,
    // whose `var` spec has Qt lists where arrays were.
    property string configText: "{\"tasks\": []}"
    // False while schedule.json is not JSON: then nothing may write it.
    property bool configReadable: true
    property bool stateDirReady: false

    readonly property bool allLoaded: tasks.length > 0 && tasks.every(task => task.loaded)

    readonly property Component taskComponent: Component {
        ScheduleTask {}
    }

    readonly property FileView configFile: FileView {
        path: rootSchedule.configPath
        preload: true
        watchChanges: true
        atomicWrites: true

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
            configReadable = false;
            return;
        }
        configReadable = true;
        configText = JSON.stringify(payload);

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
        if (spec.enabled !== undefined && typeof spec.enabled !== "boolean")
            return id + ": enabled must be true or false";
        for (const key of ["onShould", "onDone"]) {
            if (spec[key] !== undefined && !commandFor(spec[key]))
                return id + ": " + key + " needs a non-empty exec or ipc array";
        }
        if (spec.canTimeoutSeconds !== undefined && !(Number(spec.canTimeoutSeconds) >= 1))
            return id + ": canTimeoutSeconds must be a number of seconds";
        if (spec.doTimeoutSeconds !== undefined && !(Number(spec.doTimeoutSeconds) >= 1))
            return id + ": doTimeoutSeconds must be a number of seconds";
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
            // An off task still takes its turn in its group, so its sibling does
            // not run in its place, and its time is marked passed, so switching
            // it back on does not replay the run it was off for.
            if (!candidate.enabled) {
                candidate.skip();
                continue;
            }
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

    // When a task will next start: now-ish if it is due, else its next time.
    function nextRunAt(candidate, now) {
        return isDue(candidate, now) && !replaced(candidate, now) ? latestOccurrence(candidate, now) : nextOccurrence(candidate, now);
    }

    // Edits from QyUI. `changes` maps field -> value; undefined removes the
    // field. The edited task is checked before anything is written, and the
    // file is written in the same shape a person would: see formatJson.
    function updateTask(id, changes): string {
        if (!configReadable)
            return "schedule.json is not valid JSON; fix it by hand first";

        const payload = JSON.parse(configText);
        const list = Array.isArray(payload.tasks) ? payload.tasks : [];
        const index = list.findIndex(candidate => candidate && candidate.id === id);

        if (index < 0)
            return "no task " + id;

        const edited = Object.assign({}, list[index]);
        for (const key of Object.keys(changes)) {
            if (changes[key] === undefined)
                delete edited[key];
            else
                edited[key] = plain(changes[key]);
        }

        const problem = validate(edited, list.filter((other, otherIndex) => otherIndex !== index));
        if (problem.length > 0)
            return problem;

        list[index] = edited;
        payload.tasks = list;
        writeConfig(payload);
        return "";
    }

    // A new task, added at the end. Same checks as an edit.
    function addTask(spec): string {
        if (!configReadable)
            return "schedule.json is not valid JSON; fix it by hand first";

        const payload = JSON.parse(configText);
        const list = Array.isArray(payload.tasks) ? payload.tasks : [];
        const task = plain(spec);
        const problem = validate(task, list);

        if (problem.length > 0)
            return problem;

        payload.tasks = list.concat([task]);
        writeConfig(payload);
        return "";
    }

    // Removes the task from the file. Its state file stays, so re-adding the
    // same id later does not fire a run the moment it is saved.
    function removeTask(id): string {
        if (!configReadable)
            return "schedule.json is not valid JSON; fix it by hand first";

        const payload = JSON.parse(configText);
        const list = Array.isArray(payload.tasks) ? payload.tasks : [];
        const kept = list.filter(candidate => !candidate || candidate.id !== id);

        if (kept.length === list.length)
            return "no task " + id;

        payload.tasks = kept;
        writeConfig(payload);
        return "";
    }

    // What QyUI hands over may hold Qt lists, which Array.isArray rejects and
    // formatJson would write as {"0": ..., "1": ...}. JSON makes them arrays.
    function plain(value) {
        return JSON.parse(JSON.stringify(value));
    }

    // FileView does not report its own setText as a change, so apply it here
    // too; a watcher event on top only rebuilds the same tasks again.
    function writeConfig(payload) {
        const text = formatJson(payload, "") + "\n";

        configFile.setText(text);
        applyConfig(text);
    }

    // Pretty JSON that keeps argv arrays and one-field objects such as
    // {"ipc": [...]} on one line, the way schedule.json is written by hand.
    function formatJson(value, indent) {
        const inner = indent + "  ";

        if (Array.isArray(value)) {
            if (value.every(item => item === null || typeof item !== "object"))
                return "[" + value.map(item => JSON.stringify(item)).join(", ") + "]";
            return "[\n" + value.map(item => inner + formatJson(item, inner)).join(",\n") + "\n" + indent + "]";
        }
        if (value && typeof value === "object") {
            const keys = Object.keys(value);

            if (keys.length === 0)
                return "{}";
            if (keys.length === 1 && Array.isArray(value[keys[0]]) && value[keys[0]].every(item => typeof item !== "object")) {
                const oneLine = "{ " + JSON.stringify(keys[0]) + ": " + formatJson(value[keys[0]], inner) + " }";

                if (oneLine.length <= 80)
                    return oneLine;
            }
            return "{\n" + keys.map(key => inner + JSON.stringify(key) + ": " + formatJson(value[key], inner)).join(",\n") + "\n" + indent + "}";
        }
        return JSON.stringify(value);
    }

    function listText() {
        if (tasks.length === 0)
            return configError.length > 0 ? "no tasks: " + configError : "no tasks (" + configPath + ")";

        const now = new Date();
        const lines = tasks.map(candidate => {
            return candidate.id + "  " + candidate.spec.at
                + (candidate.enabled ? "" : "  off")
                + (candidate.spec.group ? "  group=" + candidate.spec.group : "")
                + "  step=" + candidate.step
                + (candidate.gated ? "  gated" : "")
                + "  last=" + (candidate.lastDoneAt || "-")
                + "  next=" + Qt.formatDateTime(nextRunAt(candidate, now), "ddd HH:mm");
        });

        return lines.join("\n") + (configError.length > 0 ? "\nproblems: " + configError : "");
    }
}
