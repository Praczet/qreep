import QtQuick

// What the city page says: the reason on top, today's list, and how an answer of
// `wildpaper status --json` is read. No Quickshell in here, so qmltestrunner can load
// it: tests/tst_city_text.qml.
QtObject {
    // A pollutant below this is not the reason the city looks as it does.
    readonly property real thickAir: 1 / 3

    // --- the answer -------------------------------------------------------------------
    // { report, error }: one of them is set. `exitCode` 66 is ours, see CityService.
    function read(stdout, stderr, exitCode) {
        const said = lastLine(stderr);

        if (exitCode === 66)
            return { report: null, error: "wildpaper was not found. It is a small wrapper in ~/.local/bin/wildpaper: put it back, then press Ctrl+R." };

        let answer = null;
        try {
            answer = JSON.parse(stdout);
        } catch (failure) {
            answer = null;
        }

        if (answer && answer.ok === true)
            return { report: answer, error: "" };
        if (answer && answer.error)
            return { report: null, error: "wildpaper: " + answer.error };
        if (exitCode !== 0)
            return { report: null, error: "wildpaper failed (exit " + exitCode + ")" + (said.length > 0 ? ": " + said : ", and did not say why.") };
        return { report: null, error: "wildpaper did not answer in JSON" + (said.length > 0 ? ": " + said : ". Is it older than status --json?") };
    }

    function lastLine(text) {
        const lines = String(text || "").split("\n").map(line => line.trim()).filter(line => line.length > 0);

        return lines.length > 0 ? lines[lines.length - 1] : "";
    }

    // --- time -------------------------------------------------------------------------
    // Python writes microseconds, which not every Date parser takes.
    function at(text) {
        if (!text)
            return null;
        const date = new Date(String(text).replace(/\.\d+/, ""));

        return isNaN(date.getTime()) ? null : date;
    }

    function calendarDays(from, to) {
        const midnight = date => new Date(date.getFullYear(), date.getMonth(), date.getDate()).getTime();

        return Math.round((midnight(to) - midnight(from)) / 86400000);
    }

    function clock(date) {
        return Qt.formatTime(date, "HH:mm");
    }

    function duration(milliseconds) {
        const minutes = Math.max(1, Math.round(milliseconds / 60000));
        const rest = minutes % 60;

        if (minutes < 60)
            return minutes + " min";
        return Math.floor(minutes / 60) + " h" + (rest > 0 ? " " + rest + " min" : "");
    }

    // "until 13:28", "until midnight", "through tomorrow": something that ends at 00:00
    // ends with the day before.
    function until(date, now) {
        if (!date)
            return "";
        const days = calendarDays(now, date);

        if (date.getHours() === 0 && date.getMinutes() === 0) {
            if (days <= 1)
                return "until midnight";
            if (days === 2)
                return "through tomorrow";
            const last = new Date(date.getFullYear(), date.getMonth(), date.getDate() - 1);
            return "through " + Qt.formatDate(last, days <= 7 ? "dddd" : "d MMMM");
        }
        if (days <= 0)
            return "until " + clock(date);
        if (days === 1)
            return "until tomorrow " + clock(date);
        return "until " + Qt.formatDate(date, "ddd d MMM") + " " + clock(date);
    }

    function day(date, now) {
        const days = calendarDays(now, date);

        return days === 0 ? "Today" : days === 1 ? "Tomorrow" : Qt.formatDate(date, "ddd d MMM");
    }

    // --- words ------------------------------------------------------------------------
    // "solar-flare" -> "Solar flare"
    function title(slug) {
        const words = String(slug || "").replace(/[-_]+/g, " ").trim();

        return words.charAt(0).toUpperCase() + words.slice(1);
    }

    function slug(name) {
        return String(name || "").toLowerCase().replace(/_/g, " ").trim().split(/\s+/).join("-");
    }

    function percent(part) {
        return Math.round(Number(part || 0) * 100) + "%";
    }

    function degrees(value) {
        if (value === null || value === undefined)
            return "";
        // Never "-0°".
        return (Math.round(Number(value)) || 0) + "°";
    }

    function join(parts) {
        return parts.filter(part => part && part.length > 0).join("  ·  ");
    }

    // Three pages of an alert, or a hack in two lines: one line here.
    function oneLine(text) {
        return String(text || "").replace(/\\n/g, " ").replace(/\s+/g, " ").trim();
    }

    function season(name, through) {
        const where = through < 0.1 ? "just begun" : through < 0.4 ? "still young" : through < 0.6 ? "halfway" : through < 0.9 ? "well along" : "nearly over";

        return title(name) + ", " + where;
    }

    function moon(lit, waxing) {
        if (lit < 0.03)
            return "new";
        if (lit > 0.97)
            return "full";
        return percent(lit) + " lit, " + (waxing ? "growing" : "shrinking");
    }

    function lamps(part) {
        if (part.lit === 0 || part.on === 0)
            return "none";
        const share = (part.on ?? part.lit) / part.of;

        return share >= 1 ? "all" : share < 0.01 ? "under 1%" : Math.min(99, Math.round(share * 100)) + "%";
    }

    function switchedOff(switches) {
        const names = Object.keys(switches || {}).filter(name => switches[name] === false);

        return names.length > 0 ? "Switched off: " + names.map(name => name.replace(/-/g, " ")).join(", ") : "";
    }

    // --- the air ----------------------------------------------------------------------
    function air(report, now) {
        return (report && report.air || []).filter(part => goesOn(part, now)).sort((a, b) => b.amount - a.amount);
    }

    // Where the names go: each at its own layer's edge, but never on another name, and
    // never below `bottom`. `edges` runs from the top down.
    function labelTops(edges, step, bottom) {
        const tops = edges.slice();

        for (let index = 1; index < tops.length; index++)
            tops[index] = Math.max(tops[index], tops[index - 1] + step);
        for (let index = tops.length - 1; index >= 0; index--)
            tops[index] = Math.min(tops[index], bottom - step * (tops.length - index));
        return tops;
    }

    // --- what goes on, and what comes ---------------------------------------------------
    // The answer can be a minute old, so what has ended since is not going on.
    function goesOn(part, now) {
        const end = part ? at(part.until) : null;

        return part !== null && part !== undefined && (end === null || end > now);
    }

    function alertNow(report, now) {
        const alert = report && report.alert ? report.alert.now : null;

        return alert && goesOn(alert, now) ? alert : null;
    }

    function policeNow(report, now) {
        const police = report ? report.police : null;

        return police && police.now === true && goesOn(police, now) ? police : null;
    }

    function alertTitle(alert) {
        if (alert.name === "custom")
            return "City alert";
        return title(alert.name).replace(/^Ai\b/, "AI");
    }

    // The alert while the AI rules, or null. After its all clear the page is ours again.
    function mayor(report, now) {
        const alert = alertNow(report, now);

        return alert && alert.name === "ai-takeover" && !alert.clearing ? alert : null;
    }

    // The star points at small print that only the signs have.
    function alertWords(alert) {
        return oneLine(alert.says).replace(/\*/g, "");
    }

    // Names that are not written as their slug says.
    readonly property var companies: ({ "govtube": "GovTube", "praczet-industry": "PraczetIndustry" })

    function eventTitle(event) {
        const target = String(event.target || "");

        switch (event.kind) {
        case "hack":
            if (target === "fokof")
                return "Every sign swears";
            return target === "no-adv" ? "Adverts hacked off" : (companies[target] || title(target)) + " hacked";
        case "no-adv":
            return "No adverts";
        case "ambience":
            return "Ambient light";
        case "chase":
            return "Police chase";
        case "inspect":
            return "Inspection";
        default:
            return title(target.length > 0 ? target : event.kind);
        }
    }

    function eventNote(event) {
        const words = event.kind === "hack" ? oneLine(event.text) : "";
        // Whom the billboard talks about.
        const whom = event.kind === "inspect" && /^b\d+-/.test(event.text || "") ? address(event.text) : "";

        return join([whom, words.length > 0 ? "“" + words + "”" : "", event.source ? "by " + event.source : ""]);
    }

    // Events in the report that are neither the alert nor the police chase: those have a
    // place of their own in it.
    function otherEvents(report, now) {
        return (report && report.events || []).filter(event => ["alert", "all-clear", "chase"].indexOf(event.kind) < 0 && goesOn(event, now));
    }

    function pollutantOf(report, event, now) {
        return event.kind === "pollution" ? air(report, now).find(part => slug(part.name) === event.target) || null : null;
    }

    function airHeadline(part, now) {
        return {
            title: title(part.name),
            note: join([percent(part.amount), part.burst ? "a burst" + (part.source ? " by " + part.source : "") : (part.why || []).join(", "), until(at(part.until), now)])
        };
    }

    // Why the city looks as it does: the first of these that is true.
    // `honest` while the plug of the AI is out.
    function headline(report, now, honest) {
        const alert = alertNow(report, now);
        // It writes its own headline.
        if (mayor(report, now) && !honest)
            return { title: alertWords(alert), note: join([alertTitle(alert), until(at(alert.until), now)]) };
        if (alert)
            return {
                title: alertTitle(alert),
                note: join([alert.clearing ? "all clear" : alertWords(alert), until(at(alert.until), now)])
            };

        const police = policeNow(report, now);
        if (police)
            return { title: "Police chase", note: join(["across the city now", until(at(police.until), now)]) };

        for (const event of otherEvents(report, now)) {
            const part = pollutantOf(report, event, now);

            if (part)
                return airHeadline(part, now);
            // A burst the rain has washed out explains nothing.
            if (event.kind !== "pollution")
                return { title: eventTitle(event), note: join([eventNote(event), until(at(event.until), now)]) };
        }

        const thickest = air(report, now)[0];
        if (thickest && thickest.amount > thickAir)
            return airHeadline(thickest, now);

        const weather = report ? report.weather : null;
        if (weather && weather.there && weather.there.condition !== "unknown")
            return {
                title: title(weather.there.condition),
                note: join([degrees(weather.there.temperature), "wind " + Math.round(weather.wind || 0) + " km/h"])
            };
        return { title: title(report && report.scene ? report.scene.name : ""), note: "nothing out of the ordinary" };
    }

    // Today, in order: { title, meta, start, end, color, lit }. `color` is empty when the
    // city gives none.
    function today(report, now) {
        if (!report)
            return [];
        const found = [];
        const started = kinds => {
            const event = (report.events || []).find(item => kinds.indexOf(item.kind) >= 0 && goesOn(item, now));
            return event ? at(event.start) : null;
        };
        const alert = alertNow(report, now);
        const police = policeNow(report, now);

        if (alert)
            found.push({ title: alertTitle(alert), meta: alert.clearing ? "all clear" : alertWords(alert), start: started(["alert", "all-clear"]), end: at(alert.until), color: alert.color || "", lit: true });
        if (police)
            found.push({ title: "Police chase", meta: "", start: started(["chase"]), end: at(police.until), color: "", lit: true });
        for (const event of otherEvents(report, now)) {
            const part = pollutantOf(report, event, now);
            found.push({ title: eventTitle(event), meta: eventNote(event), start: at(event.start), end: at(event.until), color: part ? part.color : "", lit: true });
        }
        for (const next of coming(report, now))
            if (calendarDays(now, next.start) === 0)
                found.push(next);
        return found.sort((a, b) => (a.start || now) - (b.start || now));
    }

    // After today: the quiet lines under the list.
    function later(report, now) {
        return coming(report, now).filter(next => calendarDays(now, next.start) > 0);
    }

    function coming(report, now) {
        const found = [];
        const chase = report && report.police ? at(report.police.next) : null;
        const alert = report && report.alert ? report.alert.next : null;
        const alertAt = alert ? at(alert.at) : null;

        if (chase && chase > now)
            found.push({ title: "Police chase", meta: "if the weather allows", start: chase, end: null, color: "", lit: false });
        if (alertAt && alertAt > now)
            found.push({ title: alertTitle(alert), meta: "alert", start: alertAt, end: null, color: alert.color || "", lit: false });
        return found.sort((a, b) => a.start - b.start);
    }

    function entryNote(entry, now) {
        if (entry.lit)
            return entry.end ? "now, " + duration(entry.end - now) + " left" : "now";
        return "in " + duration(entry.start - now);
    }

    // How far into the day, 0..1. What began yesterday starts at the left edge.
    function dayShare(date, now) {
        const days = calendarDays(now, date);

        if (days !== 0)
            return days < 0 ? 0 : 1;
        return (date.getHours() + date.getMinutes() / 60) / 24;
    }

    // --- the numbers ----------------------------------------------------------------------
    // 16052 -> "16,052"
    function thousands(number) {
        return String(number).replace(/\B(?=(\d{3})+$)/g, ",");
    }

    // For CityStats, or null in a scene without homes. While people should be at work it
    // counts who is out; otherwise the homes with the light on.
    function statistics(report) {
        const homes = report ? report.windows : null;

        if (!homes || !homes.of)
            return null;
        const residents = report.residents;
        const working = Boolean(residents && residents.working);
        const missing = working ? (residents.truants || []).length : 0;
        const buildings = [{ name: "HOMES", part: homes }, { name: "OFFICES", part: report.offices }].filter(item => item.part && item.part.of > 0);

        return {
            label: working ? "OUT AT WORK" : "HOMES WITH THE LIGHT ON",
            count: working ? residents.of - missing : homes.lit,
            sub: working ? (missing === 0 ? "nobody" : missing) + " at home" : "of " + thousands(homes.of),
            buildings: buildings.map(item => ({ name: item.name, share: item.part.lit / item.part.of, says: lamps(item.part) })),
            foot: !working ? "REST IS PERMITTED." : missing === 0 ? "NOBODY IS MISSING." : missing === 1 ? "SOMEBODY IS MISSING." : missing + " ARE MISSING."
        };
    }

    // For CityWanted: who is at home in working hours, four at most, or null in a scene
    // that knows nobody. The quotation marks in a name belong to it.
    function wanted(report) {
        const residents = report ? report.residents : null;

        if (!residents)
            return null;
        const truants = residents.working ? residents.truants || [] : [];
        const more = truants.length - 4;

        return {
            people: truants.slice(0, 4).map(truant => ({ who: truant.who || "Unknown", where: address(truant.at), face: Array.from(String(truant.who) + truant.at).reduce((sum, letter) => sum + letter.charCodeAt(0), 0) % 3 })),
            none: residents.working ? "NOBODY" : "NOBODY YET",
            why: residents.working ? "Everyone is at work. Thank you." : "Nobody has to be at work now.",
            foot: more > 0 ? "AND " + more + " MORE." : truants.length > 0 ? "SEEN THEM? THEY SAW YOU." : residents.working ? "KEEP IT THAT WAY." : "WE START AGAIN SOON."
        };
    }

    // For CityWatched: what the city writes down about Mr OnOne, or null where nobody knows
    // him. It uses no other name for him.
    function noone(report) {
        const files = {
            home: {
                status: "AT HOME",
                notes: ["The curtains do not help.", "He looked at the window. We looked back.", "He thinks he is alone.", "He locked the door. We are inside."],
                foot: "UNDER OBSERVATION"
            },
            work: {
                status: "AT WORK",
                notes: ["He types. We read.", "He looks behind him. Too late.", "He thinks this is his idea.", "He does not know. Do not tell him."],
                foot: "UNDER OBSERVATION"
            },
            missing: {
                status: "MISSING",
                notes: ["Not at home. Not at work.", "Nobody leaves. Look again.", "The chair is still warm.", "Ask his neighbours. Twice."],
                foot: "SUBJECT LOST. FIND HIM."
            }
        };
        const state = report ? report["mr-noone"] : null;

        return files[state] ? Object.assign({ state: state, camera: String(report.appnumber || "?").replace(/^b/, ""), where: address(report.appnumber) }, files[state]) : null;
    }

    // "b36-41-18" -> "building 36, floor 41, window 18"
    function address(at) {
        const parts = /^b(\d+)-(\d+)-(\d+)$/.exec(String(at || ""));

        return parts ? "building " + Number(parts[1]) + ", floor " + Number(parts[2]) + ", window " + Number(parts[3]) : String(at || "address unknown");
    }

    // Which of `total` windows are lit: scattered, but the same ones every time, and never
    // none (or all) of them unless that is so.
    function panes(share, total) {
        const count = share <= 0 ? 0 : share >= 1 ? total : Math.max(1, Math.min(total - 1, Math.round(share * total)));
        const order = Array.from({ length: total }, (_, index) => index).sort((a, b) => (a * 73 + 19) % 101 - (b * 73 + 19) % 101);
        const lit = new Array(total).fill(false);

        order.slice(0, count).forEach(index => lit[index] = true);
        return lit;
    }

    // --- the lies of the AI -------------------------------------------------------------
    // lies.json: { lies, error }, one of them empty.
    function readLies(text) {
        try {
            const found = JSON.parse(text);
            const missing = ["air", "today", "sky", "eyes", "plugged"].find(part => !Array.isArray(found[part]) || found[part].length === 0);

            return missing ? { lies: null, error: "it has no list \"" + missing + "\"." } : { lies: found, error: "" };
        } catch (problem) {
            return { lies: null, error: "it is not JSON: " + problem.message + "." };
        }
    }

    // One of them, whatever the number.
    function lie(lies, part, number) {
        return lies ? lies[part][number % lies[part].length] : null;
    }

    // As air() gives it. `steps` is how long this lie has been growing.
    function liedAir(lie, steps) {
        return (lie.parts || []).map(part => ({
            name: part.name,
            chemical: part.note || "",
            color: "",
            amount: Math.max(0, part.percent + (part.grows || 0) * steps) / 100
        })).sort((a, b) => b.amount - a.amount);
    }

    // As today() gives it, with a note of its own. `since` is when the lie was told.
    function liedToday(lie, since) {
        return (lie.plans || []).map(plan => ({
            title: plan.title,
            meta: "",
            note: plan.note || "",
            start: new Date(since.getTime() + (plan.in || 0) * 60000),
            end: null,
            color: "",
            lit: plan.now === true
        }));
    }

    // --- the signs ----------------------------------------------------------------------
    // Who speaks and not what is said: the same on the sign whatever it shows.
    readonly property var letterheads: ["PRACZETINDUSTRY"]
    // Whose sign it is, by a part of its name in the scene.
    readonly property var speakers: ({ "opinion": "PraczetIndustry", "praczet": "PraczetIndustry", "borant": "Borant" })

    // What the signs say, all but GovTube's, which has a card of its own: { who, words, small }. A sign with only a name on it says nothing,
    // and two with the same words count once (in an alert most of them do).
    function signs(report) {
        const seen = [];
        const found = [];

        for (const sign of report && report.slogans || []) {
            if (isBillboard(sign))
                continue;
            const lines = (sign.lines || []).map(line => oneLine(line)).filter(line => line.length > 0 && !line.startsWith("//") && !letterheads.some(head => line === head || line.startsWith(head + " ·")));
            // The star opens the small print, and the sign ends with it.
            const star = lines.findIndex(line => line.startsWith("*"));
            const small = star < 0 ? [] : lines.slice(star);
            const words = raised((star < 0 ? lines : lines.slice(0, star)).join(" ").replace(/\*/g, ""));
            const key = words.toLowerCase().replace(/[^\p{L}\p{N}]/gu, "");

            if (!/\s/.test(words) || seen.indexOf(key) >= 0)
                continue;
            seen.push(key);
            found.push({ who: speaker(sign.on), words: words, small: raised(small.join(" ").replace(/\*\s*/g, "")) });
        }
        return found;
    }

    // A raised or lowered number is a line of its own in the drawing: "O", "2" and
    // "3 × 10", "−10".
    function raised(text) {
        return text.replace(/\bO 2\b/g, "O₂").replace(/(× 10) ?([−-]\d+)/g, (_, base, power) => base + Array.from(power).map(sign => "⁰¹²³⁴⁵⁶⁷⁸⁹"[sign] || "⁻").join(""));
    }

    function isBillboard(sign) {
        return String(sign.on || "").startsWith("screen-wall");
    }

    // GovTube's screen, or null when it is dark or not in the scene. Its lines come as
    // they are drawn: the name down the side, two small lines, the news, the box.
    function broadcast(report, now) {
        const sign = (report && report.slogans || []).find(item => isBillboard(item));
        const lines = sign ? (sign.lines || []).filter(line => line.length > 0) : [];

        if (lines.length === 0)
            return null;
        const whole = lines.length >= 5;
        const news = whole ? lines.slice(3, -1) : lines.slice(1);
        // The line under the headline is the one that does not shout.
        const quiet = news.findIndex(line => line !== line.toUpperCase());
        const alert = alertNow(report, now);

        return {
            banner: lines[0],
            header: whole ? lines.slice(1, 3).join("\n") : "",
            headline: (quiet < 0 ? news : news.slice(0, quiet)).join("\n"),
            sub: quiet < 0 ? "" : news.slice(quiet).join(" "),
            foot: whole ? lines[lines.length - 1] : "",
            smiling: alert !== null && alert.name === "mandatory-happiness",
            hacked: lines[0] !== "GOVTUBE"
        };
    }

    // "sign-clinic" -> "Clinic" for one that is not in the list.
    function speaker(name) {
        const known = Object.keys(speakers).find(part => String(name || "").indexOf(part) >= 0);

        return known ? speakers[known] : title(String(name || "").replace(/^(sign-|drone:)/, ""));
    }

    // --- how fresh it is ----------------------------------------------------------------
    function footer(answeredAt, error, now) {
        if (error.length === 0)
            return answeredAt ? "wildpaper, " + clock(answeredAt) : "";
        if (!answeredAt)
            return error;
        const old = now - answeredAt;

        return error + "\nShown: the answer of " + clock(answeredAt) + (old >= 60000 ? ", " + duration(old) + " old" : "") + ".";
    }
}
