import QtQuick

// What is in the drawers: folders of { key, label, note, stamp, folders | file, needs },
// made from `wildpaper events --planned --json`, `tenants --json` and `slogans --json`. The facts are
// wildpaper's, the wording is in clerk.json ("drawers"). No Quickshell:
// tests/tst_city_drawers.qml.
QtObject {
    id: rootCityDrawersText

    required property QtObject words

    function drawers(desk, report, now) {
        const voice = desk.voice?.drawers ?? {};

        return [
            { key: "incidents", label: voice.incidents ?? "INCIDENTS", note: voice.incidentsNote ?? "", folders: incidents(desk.planned, voice, now), empty: desk.plannedError || (desk.planned ? voice.quiet : voice.wait) || "" },
            { key: "residents", label: voice.residents ?? "RESIDENTS", note: voice.residentsNote ?? "", folders: residents(desk.people, desk.houses, report, voice, now), empty: desk.peopleError || (desk.people ? voice.nobody : voice.wait) || "" },
            { key: "truth", label: voice.truth ?? "TRUTH", note: voice.truthNote ?? "", folders: truth(desk.slogans, voice), empty: desk.slogansError || (desk.slogans ? voice.silence : voice.wait) || "" }
        ];
    }

    // The same words for the same thing each time, so nothing changes while one reads.
    function pick(list, key) {
        const number = Array.from(String(key)).reduce((sum, letter) => (sum * 31 + letter.charCodeAt(0)) % 9973, 7);

        return Array.isArray(list) && list.length > 0 ? list[number % list.length] : "";
    }

    // --- what will happen by chance ---------------------------------------------------------
    function incidents(planned, voice, now) {
        const days = [];

        for (const item of planned || []) {
            const at = words.at(item.at);
            const until = words.at(item.until);

            if (!at || until && until <= now)
                continue;
            const key = Qt.formatDate(at, "yyyy-MM-dd");
            let day = days.find(other => other.key === key);

            if (!day) {
                day = { key: key, label: words.day(at, now), folders: [], moods: [] };
                days.push(day);
            }
            if (item.kind === "ambience")
                day.moods.push(item);
            else
                day.folders.push(incident(item, at, until, voice, now));
        }
        for (const day of days) {
            const count = day.folders.length;

            day.note = count === 0 ? voice.calmDay ?? "" : count + (count === 1 ? " accident" : " accidents");
            // A coloured light every hour or so: one folder for all of the day.
            if (day.moods.length > 0)
                day.folders.push(moods(day, voice));
        }
        return days;
    }

    function incident(item, at, until, voice, now) {
        const minutes = until ? Math.max(1, Math.round((until - at) / 60000)) : 0;
        const title = item.kind === "alert" ? words.alertTitle({ name: item.target }) : words.eventTitle(item);
        const key = item.kind + " " + item.target + " " + item.at;

        return {
            key: key,
            label: title,
            note: words.clock(at),
            stamp: "",
            file: {
                form: voice.incidentForm ?? "",
                title: title,
                stamp: item.sure ? voice.sure ?? "" : voice.unsure ?? "",
                lines: [
                    { label: "When", value: words.day(at, now) + ", " + words.clock(at) + (until ? " to " + words.clock(until) : "") },
                    { label: "Lasts", value: until ? words.duration(until - at) : "" },
                    { label: "Cause", value: pick((voice.causes ?? {})[item.kind], key) },
                    { label: "Blame", value: item.source ? words.title(item.source) : voice.blame ?? "" },
                    { label: "Certain", value: item.sure ? voice.certain ?? "yes" : voice.uncertain ?? "no" }
                ].filter(line => line.value.length > 0),
                remark: pick(voice.incidentRemarks, key),
                action: action(item, minutes, voice)
            }
        };
    }

    function action(item, minutes, voice) {
        const length = minutes > 0 ? [minutes + "m"] : [];
        const label = voice.now ?? "Let it happen now";

        switch (item.kind) {
        case "alert":
        case "hack":
            return { label: label, words: [item.kind, item.target].concat(length) };
        case "chase":
            // It takes 3 to 20 minutes, no other time.
            return { label: label, words: ["trigger", "police-chase", Math.max(3, Math.min(20, minutes)) + "m"] };
        case "ambience":
            return { label: label, words: ["ambience"].concat(item.color ? [String(item.color).replace("#", "")] : [], length) };
        }
        return null;
    }

    function moods(day, voice) {
        const next = day.moods[0];
        const at = words.at(next.at);
        const until = words.at(next.until);

        return {
            key: "moods",
            label: voice.moods ?? "Coloured light",
            note: "×" + day.moods.length,
            stamp: "",
            file: {
                form: voice.incidentForm ?? "",
                title: voice.moods ?? "Coloured light",
                stamp: voice.sure ?? "",
                lines: [{ label: "Cause", value: pick((voice.causes ?? {}).ambience, day.key) }],
                lights: day.moods.map(mood => ({ at: words.clock(words.at(mood.at)), color: mood.color || "", name: (voice.colors ?? {})[family(mood.color)] ?? "" })),
                remark: pick(voice.moodRemarks, day.key),
                action: action(next, until ? Math.max(1, Math.round((until - at) / 60000)) : 0, voice)
            }
        };
    }

    // "#7d93ff" -> [125, 147, 255], or null.
    function channels(color) {
        const parts = /^#?([0-9a-f]{2})([0-9a-f]{2})([0-9a-f]{2})$/i.exec(String(color || ""));

        return parts ? parts.slice(1).map(part => parseInt(part, 16)) : null;
    }

    // The plain word for a colour, for which the clerk has a better one. "" for none.
    function family(color) {
        const rgb = channels(color);

        if (!rgb)
            return "";
        const [r, g, b] = rgb;
        const most = Math.max(r, g, b);
        const range = most - Math.min(r, g, b);

        if (range < 26)
            return "grey";
        const turn = most === r ? (g - b) / range : most === g ? 2 + (b - r) / range : 4 + (r - g) / range;
        const hue = (turn * 60 + 360) % 360;

        if (hue < 12 || hue >= 335)
            return most + Math.min(r, g, b) > 330 ? "pink" : "red";
        return [[40, "orange"], [70, "yellow"], [165, "green"], [205, "cyan"], [255, "blue"], [300, "violet"], [335, "pink"]].find(part => hue < part[0])[1];
    }

    // How bright "#7d93ff" is to the eye, 0 to 1: all that a screen of one colour can show.
    function brightness(color) {
        const rgb = channels(color);

        return rgb ? (0.299 * rgb[0] + 0.587 * rgb[1] + 0.114 * rgb[2]) / 255 : 0;
    }

    // --- who lives there -------------------------------------------------------------------
    function residents(people, houses, report, voice, now) {
        if (!people)
            return [];
        const working = Boolean(report?.residents?.working);
        const truants = working ? report.residents.truants || [] : [];
        const known = (people.tenants || []).map(person => Object.assign({}, person, { truant: truants.some(other => other.at === person.at) }));

        for (const truant of truants)
            if (!known.some(person => person.at === truant.at))
                known.push({ who: truant.who, at: truant.at, truant: true });
        // Mr OnOne has the flat that the report names, whatever the list calls him.
        const noone = report ? words.noone(report) : null;
        const persons = known.map(person => noone && person.at === report.appnumber ? watched(person, noone, voice, now) : resident(person, working, voice));
        const folders = (people.buildings || []).map(building => house(building, (houses || {})[building.name], known, voice, working));

        if (persons.length > 0)
            folders.unshift({ key: "known", label: voice.known ?? "PEOPLE WE \"CARE\" ABOUT", note: String(persons.length), folders: persons });
        return folders;
    }

    // The big billboard tells everybody who is at home and not at work.
    function gossip(person, voice) {
        return { label: voice.gossip ?? "Let the city talk about this person", words: ["inspect", String(person.at), "5m"] };
    }

    // The file of Mr OnOne: what CH 4 knows, and an eye. Its note is another one every
    // minute, also while somebody reads it.
    function watched(person, noone, voice, now) {
        const own = voice.watched ?? {};
        const minute = Math.floor((now ? now.getTime() : 0) / 60000);

        return {
            key: person.at + " " + (person.who || "Unknown"),
            label: person.who || "Unknown",
            note: "",
            stamp: own.row ?? "WATCHED",
            file: {
                form: own.form ?? "",
                title: person.who || "Unknown",
                stamp: noone.state === "missing" ? own.lost ?? "MISSING" : own.stamp ?? "WATCHED",
                eye: true,
                lines: [
                    { label: "Now", value: own[noone.state] ?? noone.status.toLowerCase() },
                    { label: "Lives at", value: noone.where },
                    { label: "Camera", value: noone.camera },
                    { label: "Window", value: person.lit === undefined ? "" : person.lit ? own.lit ?? "lit now" : own.dark ?? "dark now" },
                    { label: "Work", value: person.truant ? own.truant ?? "absent" : "" },
                    { label: "Friends", value: own.neighbours ?? "" },
                    { label: "He knows", value: own.knows ?? "" }
                ].filter(line => line.value.length > 0),
                remark: noone.notes[minute % noone.notes.length],
                // wildpaper refuses while he is out: the sign would lie.
                action: noone.state === "home" ? gossip(person, voice) : null
            }
        };
    }

    function resident(person, working, voice) {
        const who = person.who || "Unknown";
        const missing = person.exists === false;

        return {
            key: person.at + " " + who,
            label: who,
            note: "",
            stamp: person.truant ? voice.truant ?? "TRUANT" : "",
            file: {
                form: voice.residentForm ?? "",
                title: who,
                stamp: person.truant ? voice.truant ?? "TRUANT" : voice.resident ?? "",
                lines: [
                    { label: "Lives at", value: missing ? person.at + ", which does not exist" : words.address(person.at) },
                    { label: "Work", value: person.truant ? voice.absent ?? "absent" : working ? voice.present ?? "present" : voice.free ?? "not now" },
                    { label: "Window", value: person.lit === undefined ? "" : person.lit ? "lit now" : "dark now" },
                    { label: "Light on", value: (person.hours || []).join("  ") }
                ].filter(line => line.value.length > 0),
                remark: pick(person.truant ? voice.truantRemarks : voice.residentRemarks, who),
                action: missing || person.in_view === false ? null : gossip(person, voice)
            }
        };
    }

    function house(building, details, known, voice, working) {
        const here = known.filter(person => String(person.at).startsWith(building.name + "-"));
        const floors = details ? (details.each_floor || []).slice().reverse().map(floor => storey(building, floor, here, voice, working)) : null;

        return {
            key: building.name,
            label: "Building " + Number(String(building.name).replace(/^\D+/, "")),
            note: building.homes + (building.homes === 1 ? " home" : " homes"),
            stamp: "",
            needs: building.name,
            folders: floors || [],
            empty: details ? voice.nobody ?? "" : voice.wait ?? ""
        };
    }

    function storey(building, floor, here, voice, working) {
        const neighbours = here.filter(person => String(person.at).split("-")[1] === String(floor.floor));
        const key = building.name + "-" + floor.floor;

        return {
            key: key,
            label: "Floor " + floor.floor,
            note: floor.homes + (floor.homes === 1 ? " home" : " homes"),
            stamp: neighbours.some(person => person.truant) ? voice.truant ?? "TRUANT" : "",
            file: {
                form: voice.floorForm ?? "",
                title: "Building " + Number(String(building.name).replace(/^\D+/, "")) + ", floor " + floor.floor,
                stamp: "",
                homes: floor.homes,
                lit: floor.lit,
                lines: [
                    { label: "Homes", value: String(floor.homes) },
                    { label: "Awake", value: floor.lit === 0 ? voice.dark ?? "nobody" : String(floor.lit) },
                    { label: "Care for", value: neighbours.map(person => (person.who || "Unknown") + (person.truant ? " (absent from work)" : "")).join(", ") || voice.unknown || "" }
                ].filter(line => line.value.length > 0),
                remark: pick(floor.lit === 0 ? voice.darkRemarks : voice.floorRemarks, key),
                action: null
            }
        };
    }

    // --- what the signs say -----------------------------------------------------------------
    // The Unclaimed are one voice among the companies: only their file tells whose they are.
    readonly property var order: ["govtube", "praczet-industry", "borant", "the-unclaimed", "roof-ads", "alerts"]

    function truth(voices, voice) {
        // Somebody new comes after those we know, the swearing after everybody.
        const place = one => one.kind === "swearing" ? order.length + 2 : (order.indexOf(one.voice) + 1) || order.length + 1;

        return (voices || []).slice().sort((a, b) => place(a) - place(b) || String(a.voice).localeCompare(b.voice)).map(one => ({
                    key: one.voice,
                    label: one.name,
                    note: one.texts.length + (one.texts.length === 1 ? " text" : " texts"),
                    stamp: one.texts.some(text => text.on_air) ? voice.onAir ?? "ON AIR" : "",
                    folders: one.texts.filter(text => !text.private).map((text, index) => slogan(one, text, index, voice)).concat(passages(one, voice))
                }));
    }

    function placard(text, voice) {
        const shown = part => String(part || "").replace(/\{\w+\}/g, voice.redacted ?? "…");

        return { head: shown(text.head), lines: text.lines.map(shown), small: shown(text.small), button: shown(text.button), sponsor: shown(text.sponsor) };
    }

    // The speeches from the private files: a passage is one file, whose sign turns the pages.
    // They cannot be sent to the signs: that would write their words down elsewhere.
    function passages(one, voice) {
        const own = (voice.texts ?? {}).private ?? {};
        const mine = own[one.voice] ?? {};
        const found = [];

        for (const text of one.texts.filter(item => item.private)) {
            const last = found.find(item => item.number === text.passage && item.group === text.group);

            if (last)
                last.pages.push(text);
            else
                found.push({ number: text.passage, group: text.group, pages: [text] });
        }
        return found.map((passage, index) => {
            const onAir = passage.pages.some(page => page.on_air);

            return {
                key: one.voice + " " + passage.group + " " + passage.number,
                label: (mine.row ?? words.title(passage.group)) + " " + passage.number,
                note: passage.pages.length + (passage.pages.length === 1 ? " page" : " pages"),
                stamp: onAir ? voice.onAir ?? "ON AIR" : "",
                file: {
                    form: mine.form ?? "",
                    title: one.name,
                    stamp: onAir ? voice.onAir ?? "ON AIR" : own.stamp ?? "",
                    sign: placard(passage.pages[0], voice),
                    pages: passage.pages.map(page => placard(page, voice)),
                    lines: (own.lines ?? []).map(line => ({ label: line[0], value: inTurn(line[1], index) })),
                    remark: inTurn(own.remarks ?? "", index),
                    action: null
                }
            };
        });
    }

    // One value, or several that take turns.
    function inTurn(values, index) {
        return Array.isArray(values) ? values[index % values.length] ?? "" : values;
    }

    function slogan(one, text, index, voice) {
        const own = (voice.texts ?? {})[one.voice] ?? {};
        const key = one.voice + " " + index;
        // Some texts have a line of their own.
        const about = (own.about ?? {})[text.lines[0]] ?? {};
        const during = text.during ? "only during: " + words.alertTitle({ name: text.during }).toLowerCase().replace(/^ai\b/, "AI") : "";
        // The hackers have no signs of their own. They get GovTube's, as always.
        const sign = one.hack || (one.kind === "hackers" ? "govtube" : "");

        return {
            key: key,
            label: own.row ? own.row + " " + (index + 1) : text.lines.join(" "),
            note: "",
            stamp: text.on_air ? voice.onAir ?? "ON AIR" : "",
            file: {
                form: own.form ?? "",
                title: one.name,
                stamp: text.on_air ? voice.onAir ?? "ON AIR" : own.stamp ?? "",
                sign: placard(text, voice),
                lines: (own.lines ?? []).map(line => ({ label: line[0], value: about[line[0]] ?? inTurn(line[1], index) })).concat({ label: "Shown", value: during }).filter(line => line.value.length > 0),
                remark: inTurn(own.remarks ?? "", index),
                // The program reads \n as the end of a line.
                action: sign ? { label: one.kind === "hackers" ? voice.release ?? "Let them say it" : voice.say ?? "Say it now", words: ["hack", sign, text.lines.join("\\n"), "20m"] } : null
            }
        };
    }

    // --- where one is -----------------------------------------------------------------------
    // The folder that is open in each column, from the keys of `path`. A key that is gone
    // (the event is over) gives way to the first of its column.
    function open(root, path) {
        const columns = [];
        let folders = root;

        for (let depth = 0; folders && folders.length > 0; depth++) {
            const found = folders.findIndex(folder => folder.key === path[depth]);
            const index = Math.max(0, found);

            columns.push({ folders: folders, index: index });
            folders = folders[index].folders;
        }
        return columns;
    }
}
