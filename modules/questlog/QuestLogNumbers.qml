import QtQuick

// What the journal shows out of the QuestLogs, and in which order. No Quickshell in here,
// so tests/tst_questlog_numbers.qml can load it. Snapshots come from QuestLogSource.
QtObject {
    id: rootQuestLogNumbers

    function waits(quest) {
        return quest.now !== null && quest.now.status === "blocked";
    }

    // The step you are at: the active one, else the blocked one, else the next to do.
    // By status, not by comparing with quest.now: a var property hands out copies.
    function currentStep(quest) {
        for (const status of ["active", "blocked", "todo"]) {
            const index = quest.steps.findIndex(step => step.status === status);

            if (index >= 0)
                return index;
        }
        return -1;
    }

    // One card per project with an active quest, the last touched one first.
    // projects: [{ id, name, snapshot }]
    function cards(projects) {
        return projects.filter(project => project.snapshot && project.snapshot.groups.active.length > 0).map(project => {
            const active = project.snapshot.groups.active;
            // What waits for someone comes first; the groups are newest first already.
            const quests = active.filter(quest => waits(quest)).concat(active.filter(quest => !waits(quest)));
            const total = active.reduce((sum, quest) => sum + quest.steps.length, 0);
            const completed = active.reduce((sum, quest) => sum + quest.completed, 0);

            return {
                id: project.id,
                name: project.name,
                quests: quests,
                waiting: active.filter(quest => waits(quest)).length,
                share: total > 0 ? completed / total : 0,
                updatedAt: active[0].updatedAt
            };
        }).sort((left, right) => right.updatedAt.localeCompare(left.updatedAt));
    }

    // The three numbers on top. now: milliseconds.
    function totals(projects, now) {
        const weekAgo = now - 7 * 24 * 3600 * 1000;
        const result = { waiting: 0, active: 0, finished: 0 };

        for (const project of projects) {
            if (!project.snapshot)
                continue;
            result.waiting += project.snapshot.groups.active.filter(quest => waits(quest)).length;
            result.active += project.snapshot.groups.active.length;
            result.finished += project.snapshot.groups.done.filter(quest => Date.parse(quest.updatedAt) >= weekAgo).length;
        }
        return result;
    }

    // Where step `index` of `count` sits on the trail: a gentle path, not a ruler.
    function trailPoint(index, count, width, height, margin) {
        const along = count > 1 ? index / (count - 1) : 0.5;

        return {
            x: margin + along * (width - margin * 2),
            y: height / 2 + Math.sin(along * Math.PI * 3) * (height / 2 - margin) * (count > 2 ? 1 : 0)
        };
    }
}
