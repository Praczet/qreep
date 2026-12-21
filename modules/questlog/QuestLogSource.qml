import QtQuick
import QtQml.Models
import Quickshell.Io

QtObject {
    id: rootQuestLogSource

    required property string projectPath
    readonly property list<string> candidates: ["docs/ai/QUESTLOG.json", "questlog.json", "QUESTLOG.json"]
    property var snapshot: null
    property string problem: "Looking for QuestLog…"
    property bool missing: false

    property Instantiator files: Instantiator {
        model: rootQuestLogSource.candidates

        delegate: FileView {
            required property string modelData
            property int result: 0 // loading, loaded, missing, unreadable
            property string contents: ""

            path: rootQuestLogSource.projectPath + "/" + modelData
            preload: true
            watchChanges: true
            printErrors: false

            onFileChanged: reload()
            onLoaded: {
                contents = text();
                result = 1;
                updateSnapshot.restart();
            }
            onLoadFailed: error => {
                result = error === FileViewError.FileNotFound ? 2 : 3;
                updateSnapshot.restart();
            }
        }
    }

    property Timer debounce: Timer {
        id: updateSnapshot
        interval: 80
        onTriggered: rootQuestLogSource.update()
    }

    // A missing path may have no watchable parent yet.
    property Timer retry: Timer {
        interval: 5 * 60 * 1000
        repeat: true
        running: rootQuestLogSource.missing
        onTriggered: rootQuestLogSource.refresh()
    }

    onProjectPathChanged: {
        snapshot = null;
        problem = "Looking for QuestLog…";
    }

    function refresh(): void {
        for (let i = 0; i < files.count; i++)
            files.objectAt(i).reload();
    }

    function update(): void {
        for (let i = 0; i < files.count; i++) {
            const file = files.objectAt(i);
            if (file.result === 0)
                return;
            if (file.result === 2)
                continue;

            missing = false;
            if (file.result === 3) {
                problem = "Could not read " + candidates[i];
                return;
            }
            try {
                snapshot = decode(JSON.parse(file.contents));
                problem = "";
            } catch (error) {
                problem = candidates[i] + " · " + (error instanceof SyntaxError ? "Invalid JSON" : error.message);
            }
            return;
        }

        missing = true;
        problem = "QuestLog file not found";
    }

    function requireField(valid, path, expected): void {
        if (!valid)
            throw new Error(path + " must be " + expected);
    }

    function isText(value): bool {
        return typeof value === "string" && value.trim().length > 0 && !/[\r\n]/.test(value);
    }

    function isTimestamp(value): bool {
        return typeof value === "string" && /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$/.test(value)
            && Number.isFinite(Date.parse(value)) && new Date(value).toISOString() === value.replace("Z", ".000Z");
    }

    function decode(log) {
        const actors = ["claude", "codex", "mimo", "adam"];
        requireField(log && log.version === 1, "$.version", "1");
        requireField(isTimestamp(log.updatedAt), "$.updatedAt", "a UTC timestamp");
        requireField(actors.includes(log.updatedBy), "$.updatedBy", "a known actor");
        requireField(Array.isArray(log.quests), "$.quests", "an array");

        const ids = new Set();
        const groups = { active: [], paused: [], done: [] };
        const blocked = [];
        for (const [index, quest] of log.quests.entries()) {
            const path = "$.quests[" + index + "]";
            requireField(quest && typeof quest.id === "string" && /^[a-z0-9]+(-[a-z0-9]+)*$/.test(quest.id) && !ids.has(quest.id), path + ".id", "a unique quest ID");
            ids.add(quest.id);
            requireField(isText(quest.title), path + ".title", "text");
            requireField(["active", "paused", "done"].includes(quest.status), path + ".status", "active, paused or done");
            requireField(actors.includes(quest.actor), path + ".actor", "a known actor");
            requireField(isTimestamp(quest.updatedAt), path + ".updatedAt", "a UTC timestamp");
            requireField(quest.note === undefined || isText(quest.note), path + ".note", "text");
            requireField(Array.isArray(quest.steps), path + ".steps", "an array");

            for (const [stepIndex, step] of quest.steps.entries()) {
                const stepPath = path + ".steps[" + stepIndex + "]";
                requireField(step && isText(step.title), stepPath + ".title", "text");
                requireField(isText(step.summary), stepPath + ".summary", "text");
                requireField(["todo", "active", "blocked", "done"].includes(step.status), stepPath + ".status", "todo, active, blocked or done");
                requireField(step.actor === undefined || actors.includes(step.actor), stepPath + ".actor", "a known actor");
            }

            const active = quest.steps.findIndex(step => step.status === "active");
            const now = active >= 0 ? active : quest.steps.findIndex(step => step.status === "blocked");
            quest.now = quest.steps[now] || null;
            if (quest.status === "active" && quest.now?.status === "blocked")
                blocked.push({ id: quest.id, quest: quest.title, title: quest.now.title, summary: quest.now.summary });
            quest.next = quest.steps.slice(now + 1).find(step => step.status === "todo") || null;
            quest.completed = quest.steps.filter(step => step.status === "done").length;
            groups[quest.status].push(quest);
        }

        for (const status of Object.keys(groups))
            groups[status].sort((left, right) => right.updatedAt.localeCompare(left.updatedAt));

        blocked.sort((left, right) => left.id.localeCompare(right.id));
        return { updatedAt: log.updatedAt, updatedBy: log.updatedBy, groups: groups, blocked: blocked };
    }
}
