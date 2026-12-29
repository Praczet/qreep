import QtQuick
import QtTest
import "../modules/city"

TestCase {
    name: "CityText"

    CityText {
        id: words
    }

    readonly property date morning: new Date(2026, 11, 29, 9, 3)

    // The morning the page was planned, in local time so the test runs in any zone.
    function report(changes) {
        return Object.assign({
            ok: true,
            scene: { id: "sector-84/sector-84", name: "Sector 84" },
            weather: { here: { condition: "overcast", temperature: 6.2 }, there: { condition: "partly-cloudy", temperature: 24.2 }, wind: 13 },
            air: [
                { name: "smog", chemical: "NO2", amount: 0.266, color: "#d99e47", until: "2026-12-31T00:00:00", burst: false, source: null, why: [] },
                { name: "chlorine leak", chemical: "Cl2", amount: 0.946, color: "#2cff25", until: "2026-12-30T00:00:00", burst: false, source: null, why: ["thick in still air"] }
            ],
            police: { now: false, until: null, next: "2026-12-29T13:22:00" },
            alert: { now: null, next: { name: "solar-flare", color: "#b48cff", at: "2027-01-07T20:36:00" } },
            events: []
        }, changes || {});
    }

    function test_an_inspection() {
        compare(words.eventTitle({ kind: "inspect", target: "inspect" }), "Inspection");
        compare(words.eventNote({ kind: "inspect", text: "b36-48-1", source: "clerk 84" }), "building 36, floor 48, window 1  ·  by clerk 84");
        compare(words.eventNote({ kind: "inspect", text: null }), "");
    }

    function test_a_leak_is_the_reason() {
        const reason = words.headline(report(), morning);

        compare(reason.title, "Chlorine leak");
        compare(reason.note, "95%  ·  thick in still air  ·  until midnight");
    }

    function test_the_reasons_have_an_order() {
        const hack = { kind: "hack", target: "borant", start: "2026-12-29T09:00:00.123456", until: "2026-12-29T09:20:00.123456", text: "That's a lie\nIntellectualist", source: "mox" };
        const police = { now: true, until: "2026-12-29T09:08:00", next: null };
        const alert = { now: { name: "solar-flare", color: "#b48cff", clearing: false, says: "SOLAR STORM*", until: "2026-12-29T09:30:00" }, next: null };

        compare(words.headline(report({ events: [hack], police: police, alert: alert }), morning).title, "Solar flare");
        compare(words.headline(report({ events: [hack], police: police }), morning).title, "Police chase");
        const reason = words.headline(report({ events: [hack] }), morning);
        compare(reason.title, "Borant hacked");
        compare(reason.note, "“That's a lie Intellectualist”  ·  by mox  ·  until 09:20");
    }

    function test_the_truth_while_the_plug_is_out() {
        const taken = report({ alert: { now: { name: "ai-takeover", clearing: false, says: "NO*", until: "2026-12-29T09:30:00" }, next: null } });

        compare(words.headline(taken, morning, true).title, "AI takeover");
    }

    function test_lies_are_read_or_refused() {
        const good = { air: [1], today: [1, 2], sky: [1], eyes: ["HI"], plugged: ["NO"] };

        compare(words.readLies(JSON.stringify(good)).error, "");
        compare(words.lie(good, "today", 5), 2);
        compare(words.lie(null, "today", 5), null);
        compare(words.readLies(JSON.stringify(Object.assign({}, good, { sky: [] }))).error, "it has no list \"sky\".");
        compare(words.readLies("{ nope").lies, null);
        verify(words.readLies("{ nope").error.startsWith("it is not JSON"));
    }

    function test_a_lie_looks_like_the_truth() {
        const air = words.liedAir({ parts: [{ name: "Doubt", note: "filtered", percent: 5, grows: -1 }, { name: "Obedience", percent: 95, grows: 1 }] }, 6);

        compare(air.map(part => part.name), ["Obedience", "Doubt"]);
        compare(words.percent(air[0].amount), "101%");
        compare(air[1].amount, 0);

        const plans = words.liedToday({ plans: [{ "in": 5, title: "You blink", note: "I count it" }] }, morning);

        compare(plans[0].start.getTime() - morning.getTime(), 300000);
        compare(plans[0].note, "I count it");
        compare(plans[0].lit, false);
    }

    function test_the_statistics() {
        const day = { windows: { lit: 2, of: 16052 }, offices: { lit: 10083, of: 10083 }, residents: { of: 16052, working: true, truants: [{}, {}] } };
        const work = words.statistics(day);

        compare(words.thousands(work.count), "16,050");
        compare(work.sub, "2 at home");
        compare(work.foot, "2 ARE MISSING.");
        compare(work.buildings.map(item => item.says), ["under 1%", "all"]);

        const night = words.statistics({ windows: { lit: 4000, of: 16052 }, offices: null, residents: { of: 16052, working: false, truants: [] } });

        compare(night.count, 4000);
        compare(night.sub, "of 16,052");
        compare(night.buildings.length, 1);
        compare(words.statistics({ windows: null }), null);
        compare(words.thousands(1234567), "1,234,567");
        compare(words.thousands(84), "84");
    }

    function test_the_wanted_list() {
        const smith = { who: "Mr \"Smith\"", at: "b36-41-18", tenant: false };
        const wanted = (working, truants) => words.wanted({ residents: { of: 16052, working: working, truants: truants } });

        compare(wanted(true, [smith]).people[0].who, "Mr \"Smith\"");
        compare(wanted(true, [smith]).people[0].where, "building 36, floor 41, window 18");
        compare(wanted(true, [smith, smith, smith, smith, smith, smith]).people.length, 4);
        compare(wanted(true, [smith, smith, smith, smith, smith, smith]).foot, "AND 2 MORE.");
        compare(wanted(true, []).why, "Everyone is at work. Thank you.");
        compare(wanted(false, [smith]).people.length, 0);
        compare(wanted(false, []).why, "Nobody has to be at work now.");
        compare(words.wanted({ residents: null }), null);
        compare(words.address("roof"), "roof");
    }

    function test_the_file_on_mr_noone() {
        const file = words.noone({ "mr-noone": "missing", appnumber: "b04-07-1" });

        compare(file.status, "MISSING");
        compare(file.camera, "04-07-1");
        compare(file.where, "building 4, floor 7, window 1");
        compare(words.noone({ "mr-noone": "work", appnumber: "b04-07-1" }).foot, "UNDER OBSERVATION");
        compare(words.noone({ "mr-noone": null, appnumber: null }), null);
        compare(words.noone({}), null);
    }

    function test_the_windows_of_the_statistics() {
        const count = share => words.panes(share, 40).filter(lit => lit).length;

        compare([0, 0.0001, 0.25, 0.999, 1].map(count), [0, 1, 10, 39, 40]);
    }

    function test_a_hacked_company_keeps_its_spelling() {
        compare(words.eventTitle({ kind: "hack", target: "govtube" }), "GovTube hacked");
        compare(words.eventTitle({ kind: "hack", target: "praczet-industry" }), "PraczetIndustry hacked");
        compare(words.eventTitle({ kind: "hack", target: "borant" }), "Borant hacked");
    }

    function test_the_ai_writes_its_own_headline_until_the_all_clear() {
        const now = { name: "ai-takeover", color: "#3df2a0", clearing: false, says: "I AM YOUR MAYOR NOW*", until: "2026-12-29T09:30:00" };
        const taken = report({ alert: { now: now, next: null } });
        const cleared = report({ alert: { now: Object.assign({}, now, { clearing: true }), next: null } });

        compare(words.mayor(taken, morning).color, "#3df2a0");
        compare(words.headline(taken, morning).title, "I AM YOUR MAYOR NOW");
        compare(words.headline(taken, morning).note, "AI takeover  ·  until 09:30");
        compare(words.mayor(cleared, morning), null);
        compare(words.headline(cleared, morning).title, "AI takeover");
        compare(words.mayor(report({}), morning), null);
    }

    function test_an_alert_without_its_star() {
        const alert = { now: { name: "solar-flare", clearing: false, says: "DO NOT ENJOY*", until: "2026-12-29T09:30:00" }, next: null };

        compare(words.headline(report({ alert: alert }), morning).note, "DO NOT ENJOY  ·  until 09:30");
    }

    function test_thin_air_leaves_it_to_the_weather() {
        const reason = words.headline(report({ air: [{ name: "smog", amount: 0.3, until: "2026-12-31T00:00:00" }] }), morning);

        compare(reason.title, "Partly cloudy");
        compare(reason.note, "24°  ·  wind 13 km/h");
    }

    function test_a_burst_is_told_by_the_air() {
        const event = { kind: "pollution", target: "praczet-vent", start: "2026-12-29T09:00:00", until: "2026-12-29T11:00:00", source: "mox" };
        const part = { name: "praczet vent", amount: 0.2, color: "#ffffff", until: "2026-12-29T11:00:00", burst: true, source: "mox", why: [] };

        compare(words.headline(report({ events: [event], air: [part] }), morning).note, "20%  ·  a burst by mox  ·  until 11:00");
        compare(words.headline(report({ events: [event], air: [] }), morning).title, "Partly cloudy");
    }

    function test_what_ended_since_the_answer_is_over() {
        const police = { now: true, until: "2026-12-29T09:02:00", next: null };

        compare(words.headline(report({ police: police }), morning).title, "Chlorine leak");
        compare(words.today(report({ police: police }), morning).length, 0);
    }

    function test_a_quiet_hill() {
        const hill = report({ air: null, police: null, alert: null, weather: null, scene: { name: "starter" } });

        compare(words.headline(hill, morning).title, "Starter");
        compare(words.today(hill, morning).length, 0);
        compare(words.later(hill, morning).length, 0);
    }

    function test_today_and_later() {
        const today = words.today(report(), morning);

        compare(today.length, 1);
        compare(today[0].title, "Police chase");
        compare(words.entryNote(today[0], morning), "in 4 h 19 min");
        const later = words.later(report(), morning);
        compare(later.length, 1);
        compare(later[0].title, "Solar flare");
    }

    function test_a_fired_chase_is_listed_once() {
        const event = { kind: "chase", target: "police-chase", start: "2026-12-29T09:01:00", until: "2026-12-29T09:04:00" };
        const today = words.today(report({ police: { now: true, until: "2026-12-29T09:04:00", next: null }, events: [event] }), morning);

        compare(today.length, 1);
        compare(words.clock(today[0].start), "09:01");
        compare(words.entryNote(today[0], morning), "now, 1 min left");
    }

    function test_what_the_signs_say() {
        const slogans = [
            { on: "sign-praczet", lines: ["PRACZET"] },
            { on: "sign-opinion", lines: ["YOUR OPINION", "MATTERS*", "* It has been corrected for you."] },
            { on: "screen-wall-1", lines: ["GOVTUBE", "OFFICIAL CITIZEN", "BROADCASTING", "THE SKY IS GREY.", "As it was yesterday."] },
            { on: "drone:praczet", lines: ["// SKY NOTICE 8-S //", "SOLAR STORM.", "DO NOT ENJOY*", "* The view has not been approved."] },
            { on: "drone:borant-logo", lines: ["SOLAR STORM. DO NOT ENJOY"] }
        ];
        const signs = words.signs(report({ slogans: slogans }));

        compare(signs.map(sign => sign.words), ["YOUR OPINION MATTERS", "SOLAR STORM. DO NOT ENJOY"]);
        compare(signs.map(sign => sign.small), ["It has been corrected for you.", "The view has not been approved."]);
    }

    function test_a_sign_in_pieces() {
        const signs = words.signs(report({ slogans: [
            { on: "a", lines: ["PRACZETINDUSTRY", "YOUR OPINION MATTERS.*", "* Approximately 3 × 10", "−10", "g after recycling."] },
            { on: "b", lines: ["PRACZETINDUSTRY · DREAM HARVESTING", "SELL YOUR DREAMS.*", "* Your body is already owned by us."] },
            { on: "c", lines: ["PRACZETINDUSTRY", "O", "2", "— OBESITY & OBEDIENCE."] }
        ] }));

        compare(signs[0].words, "YOUR OPINION MATTERS.");
        compare(signs[0].small, "Approximately 3 × 10⁻¹⁰ g after recycling.");
        compare(words.raised("3 × 10−10 g"), "3 × 10⁻¹⁰ g");
        compare(signs[1].words, "SELL YOUR DREAMS.");
        compare(signs[2].words, "O₂ — OBESITY & OBEDIENCE.");
    }

    function test_whose_sign_it_is() {
        compare(words.speaker("sign-opinion"), "PraczetIndustry");
        compare(words.speaker("drone:borant-logo"), "Borant");
        compare(words.speaker("sign-old-noodles"), "Old noodles");
        compare(words.signs(report()).length, 0);
        compare(words.signs(report({ slogans: null })).length, 0);
    }

    function govtube(lines) {
        return words.broadcast(report({ slogans: [{ on: "sign-borant", lines: ["BORANT"] }, { on: "screen-wall-1", lines: lines }] }), morning);
    }

    function test_govtube_has_the_screen() {
        const show = govtube(["GOVTUBE", "OFFICIAL CITIZEN", "BROADCASTING", "GOOD CITIZENS MAKE", "GOOD NEIGHBOURS.", "Report the others.", "STAY INFORMED. STAY LOYAL."]);

        compare(show.banner, "GOVTUBE");
        compare(show.header, "OFFICIAL CITIZEN\nBROADCASTING");
        compare(show.headline, "GOOD CITIZENS MAKE\nGOOD NEIGHBOURS.");
        compare(show.sub, "Report the others.");
        compare(show.foot, "STAY INFORMED. STAY LOYAL.");
        verify(!show.hacked && !show.smiling);
        compare(govtube(["GOVTUBE", "OFFICIAL CITIZEN", "BROADCASTING", "PEACE THROUGH", "SUPERIOR FIREPOWER.", "WANT TO KNOW MORE? WHY?"]).sub, "");
        verify(govtube(["TRUTH", "NOT OFFICIAL.", "NOT APPROVED. NOT SORRY.", "WE HAVE", "THE SCREEN.", "// SIGNAL OVERRIDE //"]).hacked);
        compare(words.broadcast(report(), morning), null);
        compare(govtube([]), null);
    }

    function test_until() {
        compare(words.until(new Date(2026, 11, 30), morning), "until midnight");
        compare(words.until(new Date(2026, 11, 31), morning), "through tomorrow");
        compare(words.until(new Date(2026, 11, 30, 8, 5), morning), "until tomorrow 08:05");
    }

    function test_names_never_overlap_or_leave_the_card() {
        compare(words.labelTops([100, 300], 50, 500), [100, 300]);
        compare(words.labelTops([100, 110, 480], 50, 500), [100, 150, 450]);
        compare(words.labelTops([470, 480], 50, 500), [400, 450]);
    }

    function test_lamps() {
        compare(words.lamps({ on: 1091, of: 1550 }), "70%");
        compare(words.lamps({ on: 1547, of: 1550 }), "99%");
        compare(words.lamps({ lit: 0, of: 16052 }), "none");
        compare(words.lamps({ lit: 3, of: 16052 }), "under 1%");
    }

    function test_answers() {
        compare(words.read('{"ok": true}', "", 0).error, "");
        verify(words.read("", "", 66).error.indexOf("~/.local/bin/wildpaper") > 0);
        compare(words.read('{"ok": false, "error": "no scene"}', "", 2).error, "wildpaper: no scene");
        compare(words.read("", "Traceback\nValueError: bad\n", 1).error, "wildpaper failed (exit 1): ValueError: bad");
        verify(words.read("Sector 84, 9:03", "", 0).error.indexOf("JSON") > 0);
        compare(words.read("oops", "", 0).report, null);
    }

    function test_an_old_answer_says_so() {
        compare(words.footer(new Date(2026, 11, 29, 8, 51), "wildpaper: no", morning), "wildpaper: no\nShown: the answer of 08:51, 12 min old.");
    }
}
