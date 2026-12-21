import QtQuick
import QtTest
import "../modules/questlog"

TestCase {
    name: "QuestLogNumbers"

    QuestLogNumbers {
        id: numbers
    }

    function quest(title, updatedAt, completed, total, now) {
        return { title: title, updatedAt: updatedAt, completed: completed, steps: Array(total).fill({}), now: now ? { status: now } : null };
    }

    function project(id, active, done) {
        return { id: id, name: id, snapshot: { groups: { active: active, paused: [], done: done || [] } } };
    }

    function test_cards() {
        const cards = numbers.cards([
            project("old", [quest("a", "2026-12-01T00:00:00Z", 1, 4, "active")]),
            project("new", [quest("b", "2026-12-03T00:00:00Z", 2, 2, null), quest("c", "2026-12-02T00:00:00Z", 1, 2, "blocked")]),
            project("idle", []),
            { id: "none", name: "none", snapshot: null }
        ]);

        compare(cards.map(card => card.id), ["new", "old"]);
        compare(cards[0].quests.map(quest => quest.title), ["c", "b"]);
        compare([cards[0].waiting, cards[0].share, cards[1].share], [1, 0.75, 0.25]);
    }

    function test_totals() {
        const now = Date.parse("2026-12-21T12:00:00Z");
        const done = [quest("x", "2026-12-20T00:00:00Z", 1, 1, null), quest("y", "2026-12-01T00:00:00Z", 1, 1, null)];

        compare(numbers.totals([project("p", [quest("a", "2026-12-01T00:00:00Z", 0, 1, "blocked")], done), { id: "none", snapshot: null }], now), { waiting: 1, active: 1, finished: 1 });
    }

    function test_no_steps_is_not_a_division() {
        compare(numbers.cards([project("p", [quest("a", "2026-12-01T00:00:00Z", 0, 0, null)])])[0].share, 0);
    }

    function test_current_step() {
        const at = statuses => numbers.currentStep({ steps: statuses.map(status => ({ status: status })) });

        compare(at(["done", "blocked", "active", "todo"]), 2);
        compare(at(["done", "blocked", "blocked"]), 1);
        compare(at(["done", "todo", "todo"]), 1);
        compare(at(["done", "done"]), -1);
        compare(at([]), -1);
    }

    function test_latest_and_news() {
        const first = quest("Old", "2026-12-01T00:00:00Z", 1, 3, "active");
        const second = quest("New", "2026-12-02T00:00:00Z", 1, 3, "active");

        first.id = "old";
        second.id = "new";
        first.steps = [{ title: "a", status: "done" }, { title: "b", status: "active" }];
        const logs = [project("p", [first]), project("q", [second])];
        const before = numbers.progress(logs);

        compare(numbers.latest(logs).key, "q/new");
        compare(numbers.latest([]), null);
        compare(numbers.news(before, before, "q"), "");
        compare(numbers.news({}, before, "q"), "");
        compare(numbers.news(before, Object.assign({}, before, { "p/old": Object.assign({}, before["p/old"], { completed: 2, next: "c" }) }), "q"), "p  ·  Next: c");
        compare(numbers.news(before, Object.assign({}, before, { "p/old": Object.assign({}, before["p/old"], { done: true }) }), "p"), "Quest done: Old");
    }

    function test_newest_is_not_the_waiting_one() {
        const waiting = quest("waits", "2026-12-01T00:00:00Z", 0, 1, "blocked");
        const card = numbers.cards([project("p", [quest("new", "2026-12-02T00:00:00Z", 0, 1, "active"), waiting])])[0];

        compare([card.quests[0].title, numbers.newest(card).title], ["waits", "new"]);
    }

    function test_wave() {
        const wave = numbers.wave(0, 10, 4, 22, 116, 30, 7);

        verify(wave[0].x >= 6.9 && wave[wave.length - 1].x <= 109.1);
        verify(wave.every(point => point.y >= 6.9 && point.y <= 23.1));
        compare(numbers.wavePoint(4, 4, 22, 116, 30, 7).x, 58);
        compare(numbers.wave(3, 3, 3, 22, 116, 30, 7).length, 0);
        // Before the first step there is no path.
        compare(numbers.wave(0, 10, 0, 22, 116, 30, 7)[0].x, 58);
    }

    function test_trail_stays_inside() {
        for (const count of [1, 2, 3, 24, 74]) {
            for (let index = 0; index < count; index++) {
                const point = numbers.trailPoint(index, count, 1000, 120, 26);

                verify(point.x >= 26 && point.x <= 974 && point.y >= 25.9 && point.y <= 94.1);
            }
        }
    }
}
