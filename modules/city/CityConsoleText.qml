import QtQuick

// The grammar of the clerk's terminal: what was typed, what it means, how it could go on,
// and what help says. `commands` is that of `wildpaper help --json`, `voice` is
// clerk.json. No Quickshell: tests/tst_city_console.qml.
QtObject {
    id: rootCityConsoleText

    // The terminal's own words; all others belong to wildpaper.
    readonly property var own: ["clear", "drawers", "exit", "refine"]

    // --- what was typed -------------------------------------------------------------------
    // { words: [{ text, quoted }], open, trailing }: `open` has a quote without its other
    // half, `trailing` ends with a space, so the next word has begun.
    function split(line) {
        const words = [];
        let word = null;
        let quote = "";

        for (let i = 0; i < line.length; i++) {
            const letter = line[i];

            if (quote.length > 0) {
                if (letter === quote)
                    quote = "";
                else if (letter === "\\" && line[i + 1] === quote)
                    word.text += line[++i];
                else
                    word.text += letter;
            } else if (letter === "\"" || letter === "'" && word === null) {
                quote = letter;
                word = word || { text: "", quoted: true };
                word.quoted = true;
            } else if (/\s/.test(letter)) {
                if (word)
                    words.push(word);
                word = null;
            } else {
                word = word || { text: "", quoted: false };
                word.text += letter;
            }
        }
        if (word)
            words.push(word);
        return { words: words, open: quote.length > 0, trailing: word === null };
    }

    // Where `cd` goes: { drawer }, { back: true }, or null for a place that is not there.
    function place(words) {
        const name = (words[0]?.text ?? "").toLowerCase().replace(/^\.\//, "").replace(/\/+$/, "");

        if (["", "~", ".."].indexOf(name) >= 0)
            return { back: true };
        if (name === "drawers")
            return { drawer: "" };
        return ["incidents", "residents", "truth"].indexOf(name) >= 0 ? { drawer: name } : null;
    }

    // What the clerk says to a word from another shell, as lines, or null. Nothing runs.
    function shell(voice, word, number) {
        const said = pick(Object.prototype.hasOwnProperty.call(voice?.shell ?? {}, word) ? voice.shell[word] : null, number);

        return said ? [].concat(said) : null;
    }

    // The history as it is approved: with lines that nobody typed, always at the same places,
    // and without some that somebody did. The arrow keys still know the real one.
    function approved(history, voice) {
        const own = voice?.history ?? {};
        const planted = own.planted ?? [];
        const lines = [];

        history.forEach((line, index) => {
            lines.push((own.removed ?? []).indexOf(line.toLowerCase()) >= 0 ? own.gap ?? "" : line);
            if (index % 3 === 0 && planted.length > 0)
                lines.push(planted[index / 3 % planted.length]);
        });
        return own.last ? lines.concat(own.last) : lines;
    }

    // The command at the front, "tree ff" before "trees": { command, rest }, or null.
    function find(commands, words) {
        for (const count of [2, 1]) {
            if (words.length < count)
                continue;
            const name = words.slice(0, count).map(word => word.text.toLowerCase()).join(" ");
            const command = (commands || []).find(item => item.name === name);

            if (command)
                return { command: command, rest: words.slice(count) };
        }
        return null;
    }

    // Nobody has to type the name of the program, but may.
    function meant(line) {
        const typed = split(line);

        if (typed.words.length > 0 && typed.words[0].text === "wildpaper")
            typed.words.shift();
        return typed;
    }

    // "reads", "for a while" or "lasting". What cannot be told is lasting.
    function effect(command, rest) {
        const bare = rest.every(word => word.text === "--json");

        return (bare ? command.effect_bare : command.effect) || command.effect || "lasting";
    }

    // The arguments for the program, without a shell in between.
    function argv(command, rest, signature) {
        const flags = [];
        const values = [];

        for (let i = 0; i < rest.length; i++) {
            const word = rest[i];

            if (word.quoted || !/^-./.test(word.text)) {
                values.push(word.text);
                continue;
            }
            flags.push(word.text);
            const option = flagOf(command, word.text);
            if (option && option.kind !== "switch" && word.text.indexOf("=") < 0 && i + 1 < rest.length)
                flags.push(rest[++i].text);
        }
        if (signature && flagOf(command, "--from") && !flags.some(flag => /^--from(=|$)/.test(flag)))
            flags.push("--from", signature);
        // Words that begin with a dash would be read as options.
        const guard = values.some(value => value.startsWith("-")) ? ["--"] : [];

        return command.name.split(" ").concat(flags, guard, values);
    }

    function flagOf(command, text) {
        return (command.arguments || []).find(argument => argument.flag && argument.flag === text.split("=")[0]) || null;
    }

    // --- how it could go on ---------------------------------------------------------------
    // { start, options }: the options replace the line from `start` on.
    function complete(commands, line) {
        const typed = meant(line);
        const last = typed.trailing ? { text: "", quoted: false } : typed.words[typed.words.length - 1];
        const before = typed.trailing ? typed.words : typed.words.slice(0, -1);

        if (typed.open || last.quoted)
            return { start: line.length, options: [] };
        const start = line.length - last.text.length;
        const fitting = options => ({ start: start, options: options.filter(option => option.startsWith(last.text.toLowerCase()) && option !== last.text) });
        const names = (commands || []).map(command => command.name);

        if (before.length === 0)
            return fitting(names.filter(name => name.indexOf(" ") < 0).concat(names.filter(name => name.indexOf(" ") > 0).map(name => name.split(" ")[0]), own).filter((name, index, all) => all.indexOf(name) === index).sort());
        // "tree " goes on with its second half.
        const halves = before.length === 1 ? names.filter(name => name.startsWith(before[0].text + " ")).map(name => name.split(" ")[1]) : [];
        const found = find(commands, before);

        if (!found)
            return fitting(halves);
        if (found.command.name === "help")
            return fitting(names.concat("all"));
        const command = found.command;
        const previous = found.rest.length > 0 ? flagOf(command, found.rest[found.rest.length - 1].text) : null;

        if (previous && previous.kind !== "switch")
            return fitting(choices(previous));
        if (last.text.startsWith("-"))
            return fitting((command.arguments || []).filter(argument => argument.flag).map(argument => argument.flag));

        const given = [];
        for (let i = 0; i < found.rest.length; i++) {
            const option = found.rest[i].quoted ? null : flagOf(command, found.rest[i].text);

            if (!option)
                given.push(found.rest[i].text);
            else if (option.kind !== "switch")
                i++;
        }
        const open = (command.arguments || []).filter(argument => !argument.flag && (!argument.only_for || argument.only_for.indexOf(given[0]) >= 0));
        // Words may be left out before a duration, so both are possible there.
        const next = open.slice(given.length);
        const likely = next.length > 0 && !next[0].required && (next[0].skippable || choices(next[0]).length === 0) ? next : next.slice(0, 1);

        return fitting(likely.reduce((all, argument) => all.concat(choices(argument)), halves));
    }

    function choices(argument) {
        return argument.choices && argument.choices.length > 0 ? argument.choices : argument.kind === "duration" && argument.default ? [String(argument.default)] : [];
    }

    // What they all begin with.
    function common(options) {
        return options.reduce((shared, option) => {
            let length = 0;

            while (length < shared.length && shared[length] === option[length])
                length++;
            return shared.slice(0, length);
        }, options[0] || "");
    }

    // The command that was perhaps meant, or "".
    function nearest(commands, text) {
        const names = (commands || []).map(command => command.name).concat(own);
        const best = names.map(name => ({ name: name, far: distance(name, text.toLowerCase()) })).sort((a, b) => a.far - b.far)[0];

        return best && best.far <= Math.max(1, Math.floor(text.length / 3)) ? best.name : "";
    }

    function distance(a, b) {
        let row = Array.from({ length: b.length + 1 }, (_, index) => index);

        for (let i = 1; i <= a.length; i++) {
            const next = [i];

            for (let j = 1; j <= b.length; j++)
                next[j] = Math.min(row[j] + 1, next[j - 1] + 1, row[j - 1] + (a[i - 1] === b[j - 1] ? 0 : 1));
            row = next;
        }
        return row[b.length];
    }

    // --- what help says --------------------------------------------------------------------
    function group(command) {
        if (command.effect === "reads")
            return "look";
        if (command.effect === "for a while")
            return "happen";
        return command.effect_bare === "reads" ? "set" : "paper";
    }

    // Lines of { kind, text }. The paperwork (pictures, trees, sheets) only on request.
    function helpAll(commands, voice, everything) {
        const lines = [];
        const wide = 14;
        const paper = commands.filter(command => group(command) === "paper").length;

        for (const name of ["look", "happen", "set", "paper"]) {
            const found = commands.filter(command => group(command) === name);

            if (found.length === 0 || name === "paper" && !everything)
                continue;
            lines.push({ kind: "head", text: (voice?.groups ?? {})[name] || name.toUpperCase() });
            for (const command of found)
                lines.push({ kind: "fact", text: "  " + command.name.padEnd(wide) + (voice?.commands?.[command.name] ?? command.help) + (command.works_here ? "" : "  (not now)") });
        }
        lines.push({ kind: "head", text: "" });
        if (!everything && paper > 0)
            lines.push({ kind: "fact", text: "  help all      " + paper + " more, which make pictures, or change the trees and the desktop" });
        lines.push({ kind: "fact", text: "  drawers       " + (voice?.drawers?.help ?? "What is planned, and who lives here.") });
        lines.push({ kind: "fact", text: "  refine        " + (voice?.refinement?.help ?? "Numbers, to be sorted.") });
        lines.push({ kind: "fact", text: "  help alert    one command, in plain words" });
        lines.push({ kind: "fact", text: "  clear, exit   an empty screen, or back to the page" });
        return lines;
    }

    function form(command) {
        return [command.name].concat((command.arguments || []).filter(argument => !argument.flag).map(argument => argument.required ? "<" + argument.name + ">" : "[" + argument.name + "]")).join(" ");
    }

    function helpOne(command, voice) {
        const lines = [];
        const remark = voice?.commands?.[command.name];
        const lasts = { "reads": "Only looks. Changes nothing.", "for a while": "Ends by itself, or with calm.", "lasting": "Lasts. It asks before it does it." };

        if (remark)
            lines.push({ kind: "clerk", text: remark });
        lines.push({ kind: "fact", text: "  " + command.help });
        lines.push({ kind: "fact", text: "  " + (command.effect === "lasting" && command.effect_bare === "reads" ? "Alone it only looks. With a value it lasts, and asks first." : lasts[command.effect] || lasts.lasting) });
        if (!command.works_here)
            lines.push({ kind: "fact", text: "  Not possible now: " + (command.name === "calm" ? "nothing goes on that could end." : "this scene has nothing for it.") });
        lines.push({ kind: "head", text: "" }, { kind: "head", text: "  " + form(command) });
        for (const argument of command.arguments || []) {
            if (argument.flag === "--json" || argument.flag === "--no-render")
                continue;
            const name = argument.flag || argument.name;
            const values = argument.choices && argument.choices.length > 0 ? argument.choices.join(" · ") : argument.help;

            lines.push({ kind: "fact", text: "    " + name.padEnd(12) + values + limits(argument) });
        }
        if ((command.examples || []).length > 0) {
            lines.push({ kind: "head", text: "" }, { kind: "head", text: "  For example" });
            command.examples.forEach(example => lines.push({ kind: "fact", text: "    " + example.replace(/^wildpaper /, "") }));
        }
        return lines;
    }

    function limits(argument) {
        const parts = [];

        if (argument.only_for)
            parts.push("only for " + argument.only_for.join(", "));
        if (argument.kind === "duration") {
            if (argument.default)
                parts.push("else " + argument.default);
            if (argument.most)
                parts.push("at most " + argument.most);
            for (const name of Object.keys(argument.unless || {}))
                parts.push(name + ": " + argument.unless[name].least + " to " + argument.unless[name].most);
        }
        return parts.length > 0 ? "  (" + parts.join("; ") + ")" : "";
    }

    // --- what wildpaper said ---------------------------------------------------------------
    function lines(output) {
        return String(output || "").replace(/\x1b\[[0-9;]*[A-Za-z]/g, "").replace(/\s+$/, "").split("\n").filter((line, index, all) => all.length > 1 || line.length > 0);
    }

    // The complaint without the usage in front of it.
    function complaint(stderr, stdout) {
        const all = lines(stderr).length > 0 ? lines(stderr) : lines(stdout);
        const at = all.findIndex(line => /(^|: )error: /.test(line));

        return at < 0 ? all.slice(-3) : [all[at].replace(/^.*?error: /, "")].concat(all.slice(at + 1));
    }

    function readHelp(stdout, stderr, exitCode) {
        if (exitCode === 66)
            return { commands: null, error: "wildpaper is not installed: there is no such command in PATH." };
        try {
            const found = JSON.parse(stdout);

            if (found.ok && Array.isArray(found.commands))
                return { commands: found.commands, error: "" };
            return { commands: null, error: found.error || "wildpaper gave no list of commands." };
        } catch (problem) {
            return { commands: null, error: "`wildpaper help --json` did not answer in JSON" + (lines(stderr).length > 0 ? ": " + complaint(stderr, "").join(" ") : ".") };
        }
    }

    function pick(list, number) {
        return Array.isArray(list) && list.length > 0 ? list[number % list.length] : "";
    }
}
