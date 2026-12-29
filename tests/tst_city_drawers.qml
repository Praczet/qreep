import QtQuick
import QtTest
import "../modules/city"

TestCase {
    name: "CityDrawersText"

    CityDrawersText {
        id: content
        words: CityText {}
    }

    readonly property date now: new Date(2026, 11, 29, 10, 0)
    readonly property var voice: ({ colors: { blue: "loyal blue" }, causes: { hack: ["a password"] }, truant: "TRUANT" })

    function planned() {
        return [
            { kind: "hack", target: "govtube", at: "2026-12-29T09:00:00", until: "2026-12-29T09:05:00", sure: true, source: null, color: null },
            { kind: "chase", target: "police-chase", at: "2026-12-29T13:22:00", until: "2026-12-29T13:28:50", sure: false, source: null, color: null },
            { kind: "ambience", target: "ambience", at: "2026-12-29T16:16:00", until: "2026-12-29T16:21:00", sure: true, source: "pink hour", color: "#7d93ff" },
            { kind: "ambience", target: "ambience", at: "2026-12-29T17:17:00", until: "2026-12-29T17:22:00", sure: true, source: "pink hour", color: "#6cc9ea" },
            { kind: "hack", target: "govtube", at: "2026-12-30T18:52:00", until: "2026-12-30T18:57:00", sure: true, source: "The Unclaimed", color: null },
            { kind: "alert", target: "solar-flare", at: "2027-01-07T20:36:00", until: "2027-01-07T21:11:00", sure: true, source: "the city", color: null }
        ];
    }

    function test_accidents_are_filed_by_day() {
        const days = content.incidents(planned(), voice, now);

        compare(days.map(day => day.label), ["Today", "Tomorrow", "Thu 7 Jan"]);
        // What is over is gone, and the lights of a day are one folder.
        compare(days[0].folders.map(folder => folder.label), ["Police chase", "Coloured light"]);
        compare(days[0].note, "1 accident");
        compare(days[0].folders[1].note, "×2");
        compare(days[1].folders[0].file.lines.find(line => line.label === "Cause").value, "a password");
        compare(days[1].folders[0].file.lines.find(line => line.label === "Blame").value, "The Unclaimed");
    }

    function test_what_the_button_does() {
        const days = content.incidents(planned(), voice, now);

        compare(days[0].folders[0].file.action.words, ["trigger", "police-chase", "7m"]);
        compare(days[0].folders[1].file.action.words, ["ambience", "7d93ff", "5m"]);
        compare(days[1].folders[0].file.action.words, ["hack", "govtube", "5m"]);
        compare(days[2].folders[0].file.action.words, ["alert", "solar-flare", "35m"]);
        compare(content.action({ kind: "chase" }, 90, voice).words[2], "20m");
        compare(content.action({ kind: "something-new" }, 5, voice), null);
    }

    function test_the_lights_of_a_day() {
        const file = content.incidents(planned(), voice, now)[0].folders[1].file;

        compare(file.lights, [{ at: "16:16", color: "#7d93ff", name: "loyal blue" }, { at: "17:17", color: "#6cc9ea", name: "" }]);
        compare(["#7d93ff", "#6cc9ea", "#7fdcae", "#f0d47a", "#ffa870", "#ff7f8a", "#6d338b", "#c01818", "#888a88", null].map(content.family), ["blue", "cyan", "green", "yellow", "orange", "pink", "violet", "red", "grey", ""]);
        compare(content.brightness("#000000"), 0);
        fuzzyCompare(content.brightness("#ffffff"), 1, 0.001);
        verify(content.brightness("#ffe08a") > content.brightness("#5a2a86"));
        compare(content.brightness(null), 0);
    }

    function people() {
        return { tenants: [{ who: "Mr John Doe", at: "b36-48-1", exists: true, lit: true, hours: ["06:30-08:00"] }], buildings: [{ name: "b03", homes: 1 }, { name: "b36", homes: 5 }] };
    }

    function test_residents() {
        const report = { residents: { working: true, truants: [{ who: "Mr John Doe", at: "b36-48-1", tenant: true }, { who: "Ms Two", at: "b03-40-2", tenant: false }] } };
        const houses = { b36: { each_floor: [{ floor: 30, homes: 2, lit: 0 }, { floor: 48, homes: 3, lit: 1 }] } };
        const folders = content.residents(people(), houses, report, voice);

        compare(folders.map(folder => folder.label), ["PEOPLE WE \"CARE\" ABOUT", "Building 3", "Building 36"]);
        compare(folders[0].folders.map(folder => folder.label + " " + folder.stamp), ["Mr John Doe TRUANT", "Ms Two TRUANT"]);
        compare(folders[1].folders, []);
        compare(folders[1].needs, "b03");
        compare(folders[2].folders.map(floor => floor.label), ["Floor 48", "Floor 30"]);
        compare(folders[2].folders[0].stamp, "TRUANT");
        compare(folders[2].folders[1].stamp, "");

        const evening = content.residents(people(), {}, { residents: { working: false, truants: [] } }, voice);
        compare(evening[0].folders[0].stamp, "");
        compare(content.residents(null, {}, null, voice), []);
    }

    function test_the_one() {
        const list = people();
        list.tenants.push({ who: "Mr NoOne", at: "b04-57-1", exists: true, lit: true, hours: null });
        const said = (state, truants, minute) => content.residents(list, {}, { "mr-noone": state, appnumber: "b04-57-1", residents: { working: true, truants: truants } }, voice, new Date(2026, 11, 29, 10, minute))[0].folders[1];
        const value = (folder, label) => folder.file.lines.find(line => line.label === label)?.value;

        const work = said("work", [], 0);
        compare(work.label, "Mr NoOne");
        compare(work.stamp, "WATCHED");
        compare(work.file.eye, true);
        compare(value(work, "Now"), "at work");
        compare(value(work, "Work"), undefined);
        verify(said("work", [], 1).file.remark !== work.file.remark);
        // The one who is at home during working hours is still watched, not only a truant.
        const home = said("home", [{ who: "Mr NoOne", at: "b04-57-1" }], 0);
        compare(home.stamp, "WATCHED");
        compare(value(home, "Work"), "absent");
        compare(said("missing", [], 0).file.stamp, "MISSING");
        // Where the report does not know him he is a tenant like others.
        compare(content.residents(list, {}, null, voice, now)[0].folders[1].stamp, "");
    }

    function test_the_way() {
        const root = [{ key: "a", folders: [{ key: "x", folders: [] }, { key: "y", file: {} }] }, { key: "b", folders: [] }];

        compare(content.open(root, ["a", "y"]).map(column => column.index), [0, 1]);
        compare(content.open(root, ["a", "gone"]).map(column => column.index), [0, 0]);
        compare(content.open(root, ["b"]).length, 1);
    }

    function test_nothing_known_yet() {
        const drawers = content.drawers({ voice: null, planned: null, plannedError: "no", people: null, peopleError: "", houses: {} }, null, now);

        compare(drawers.length, 2);
        compare(drawers[0].empty, "no");
        compare(content.open(drawers, []).length, 1);
    }
}
