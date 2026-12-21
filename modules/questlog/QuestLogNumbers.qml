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

    // The quest updated last, in any project: { key, project, name, quest } or null.
    function latest(projects) {
        const found = [];

        for (const project of projects)
            for (const quest of project.snapshot ? project.snapshot.groups.active.slice(0, 1) : [])
                found.push({ key: project.id + "/" + quest.id, project: project.id, name: project.name, quest: quest });
        return found.sort((left, right) => right.quest.updatedAt.localeCompare(left.quest.updatedAt))[0] ?? null;
    }

    // The card's quest that was updated last. The first one may only be waiting the longest.
    function newest(card) {
        return card.quests.reduce((best, quest) => quest.updatedAt > best.updatedAt ? quest : best);
    }

    // How far every quest is, to compare with later.
    function progress(projects) {
        const result = {};

        for (const project of projects) {
            for (const quest of project.snapshot ? project.snapshot.groups.active.concat(project.snapshot.groups.paused, project.snapshot.groups.done) : [])
                result[project.id + "/" + quest.id] = {
                    project: project.id,
                    name: project.name,
                    title: quest.title,
                    updatedAt: quest.updatedAt,
                    completed: quest.completed,
                    done: quest.status === "done",
                    next: quest.steps[currentStep(quest)]?.title ?? ""
                };
        }
        return result;
    }

    // What to say about it, or "". New quests are no news: nothing in them got finished.
    // The project is left out when it is the one the pill already names.
    function news(before, after, shownProject) {
        const moved = Object.keys(after).filter(key => before[key] && !before[key].done && (after[key].done || after[key].completed > before[key].completed)).map(key => after[key]).sort((left, right) => right.updatedAt.localeCompare(left.updatedAt))[0];

        if (!moved)
            return "";

        const where = moved.project === shownProject ? "" : moved.name + "  ·  ";

        if (moved.done)
            return where + "Quest done: " + moved.title;
        return where + (moved.next.length > 0 ? "Next: " + moved.next : "All steps done: " + moved.title);
    }

    // The wave in the bar. `at` is the step in the middle; between two steps while it moves.
    function wavePoint(index, at, spacing, width, height, margin) {
        return {
            x: width / 2 + (index - at) * spacing,
            y: height / 2 - Math.sin(index * 1.35) * (height / 2 - margin)
        };
    }

    // The part of it from one step to another that fits.
    function wave(from, to, at, spacing, width, height, margin) {
        const reach = (width / 2 - margin) / spacing;
        const start = Math.max(from, at - reach);
        const end = Math.min(to, at + reach);
        const pieces = 40;

        if (end - start < 0.01)
            return [];
        return Array.from({ length: pieces + 1 }, (_, index) => wavePoint(start + (end - start) * index / pieces, at, spacing, width, height, margin));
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
