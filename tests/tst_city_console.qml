import QtQuick
import QtTest
import "../modules/city"

TestCase {
    name: "CityConsoleText"

    CityConsoleText {
        id: grammar
    }

    readonly property var from: ({ name: "from", flag: "--from", kind: "text", help: "who" })
    readonly property var commands: [
        { name: "help", help: "Lists.", effect: "reads", effect_bare: "reads", works_here: true, arguments: [{ name: "command", flag: null, kind: "text" }] },
        { name: "alert", help: "Raises an emergency.", effect: "for a while", effect_bare: "for a while", works_here: true, examples: ["wildpaper alert lockdown 20m"], arguments: [
                { name: "name", flag: null, required: true, kind: "choice", choices: ["custom", "lockdown", "solar-flare"] },
                { name: "words", flag: null, kind: "text", only_for: ["custom"], help: "What they say." },
                { name: "duration", flag: null, kind: "duration", "default": "20m", least: "1s", most: "24h" }, from] },
        { name: "banners", help: "The banners.", effect: "lasting", effect_bare: "reads", works_here: true, arguments: [{ name: "state", flag: null, kind: "choice", choices: ["on", "off"] }] },
        { name: "calm", help: "Ends an event.", effect: "for a while", effect_bare: "for a while", works_here: false, arguments: [] },
        { name: "trees", help: "Trees.", effect: "lasting", effect_bare: "reads", works_here: true, arguments: [] },
        { name: "tree ff", help: "Older.", effect: "lasting", effect_bare: "lasting", works_here: true, arguments: [{ name: "by", flag: null, required: true, kind: "duration" }] }
    ]

    function texts(line) {
        return grammar.split(line).words.map(word => word.text);
    }

    function argv(line, signature) {
        const found = grammar.find(commands, grammar.meant(line).words);

        return grammar.argv(found.command, found.rest, signature || "");
    }

    function test_splitting() {
        compare(texts("alert custom \"Stay inside\" 1h"), ["alert", "custom", "Stay inside", "1h"]);
        compare(texts("  a   b "), ["a", "b"]);
        compare(texts("hack x \"say \\\"no\\\"\""), ["hack", "x", "say \"no\""]);
        compare(texts("hack x THAT'S"), ["hack", "x", "THAT'S"]);
        verify(grammar.split("alert \"x").open);
        verify(grammar.split("alert ").trailing);
        compare(texts("a \"\""), ["a", ""]);
    }

    function test_nothing_reaches_a_shell() {
        compare(argv("alert custom \"$(reboot); rm -rf ~\" 1h"), ["alert", "custom", "$(reboot); rm -rf ~", "1h"]);
    }

    function test_finding() {
        compare(grammar.find(commands, grammar.meant("wildpaper tree ff 3d").words).command.name, "tree ff");
        compare(grammar.find(commands, grammar.meant("ALERT lockdown").words).rest.length, 1);
        compare(grammar.find(commands, grammar.meant("tree").words), null);
        compare(grammar.nearest(commands, "alrt"), "alert");
        compare(grammar.nearest(commands, "xyzzy"), "");
    }

    function test_words_from_another_shell() {
        const said = { shell: { ls: [["a", "b"]], rm: ["No."] } };

        compare(grammar.shell(said, "ls", 5), ["a", "b"]);
        compare(grammar.shell(said, "rm", 5), ["No."]);
        compare(grammar.shell(said, "toString", 0), null);
        compare(grammar.shell(null, "ls", 0), null);
        const place = line => grammar.place(grammar.split(line).words);
        compare(place("Incidents/").drawer, "incidents");
        compare(place("./residents").drawer, "residents");
        verify(place("..").back);
        verify(place("").back);
        compare(place("/etc"), null);
    }

    function test_the_approved_history() {
        const own = { history: { planted: ["log", "report"], removed: ["free"], gap: "(no)", last: "notify" } };

        compare(grammar.approved(["ls", "Free", "pwd", "ps", "top"], own), ["ls", "log", "(no)", "pwd", "ps", "report", "top", "notify"]);
        compare(grammar.approved(["ls"], own), ["ls", "log", "notify"]);
        compare(grammar.approved(["ls", "free"], null), ["ls", "free"]);
    }

    function test_the_effect() {
        const effect = line => { const found = grammar.find(commands, grammar.meant(line).words); return grammar.effect(found.command, found.rest); };

        compare(effect("banners"), "reads");
        compare(effect("banners off"), "lasting");
        compare(effect("alert lockdown"), "for a while");
        compare(grammar.effect({}, []), "lasting");
    }

    function test_the_arguments() {
        compare(argv("alert lockdown 5m", "clerk 84"), ["alert", "--from", "clerk 84", "lockdown", "5m"]);
        compare(argv("alert lockdown --from mox", "clerk 84"), ["alert", "--from", "mox", "lockdown"]);
        compare(argv("alert custom \"-no-\""), ["alert", "--", "custom", "-no-"]);
        compare(argv("tree ff 3d", "clerk 84"), ["tree", "ff", "3d"]);
    }

    function test_completing() {
        const options = line => grammar.complete(commands, line).options;

        compare(options("al"), ["alert"]);
        compare(options("tre"), ["tree", "trees"]);
        compare(options("tree "), ["ff"]);
        compare(options("alert "), ["custom", "lockdown", "solar-flare"]);
        compare(options("alert so"), ["solar-flare"]);
        compare(options("alert lockdown "), ["20m"]);
        compare(options("alert custom "), ["20m"]);
        compare(options("alert --"), ["--from"]);
        compare(options("alert --from "), []);
        compare(options("alert --from me "), ["custom", "lockdown", "solar-flare"]);
        compare(options("help ban"), ["banners"]);
        compare(options("alert custom \"Stay"), []);
        compare(options("nonsense "), []);
        // A word that may be left out leaves its place to the next.
        const inspect = [{ name: "inspect", arguments: [{ name: "address", flag: null, kind: "choice", choices: ["b01-42-16"], skippable: true }, { name: "duration", flag: null, kind: "duration", "default": "5m" }] }];
        compare(grammar.complete(inspect, "inspect ").options, ["b01-42-16", "5m"]);
        compare(grammar.complete(commands, "alert so").start, 6);
        compare(grammar.complete(null, "al").options, []);
        compare(grammar.common(["solar", "solid"]), "sol");
    }

    function test_help() {
        const voice = { commands: { alert: "Informs." }, groups: { look: "TO LOOK" } };
        const some = grammar.helpAll(commands, voice, false).map(line => line.text).join("\n");

        verify(some.indexOf("TO LOOK") >= 0);
        verify(some.indexOf("Informs.") >= 0);
        verify(some.indexOf("Ends an event.  (not now)") >= 0);
        verify(some.indexOf("tree ff") < 0);
        verify(some.indexOf("help all      1 more") >= 0);
        verify(grammar.helpAll(commands, null, true).some(line => line.text.indexOf("tree ff") >= 0));

        const one = grammar.helpOne(commands[1], voice).map(line => line.text);
        compare(one[0], "Informs.");
        compare(one[1], "  Raises an emergency.");
        verify(one.indexOf("  alert <name> [words] [duration]") > 0);
        verify(one.indexOf("    alert lockdown 20m") > 0);
        verify(one.some(line => line.indexOf("only for custom") > 0));
    }

    function test_what_it_said() {
        compare(grammar.lines("\x1b[31mred\x1b[0m\nblue\n"), ["red", "blue"]);
        compare(grammar.lines(""), []);
        compare(grammar.complaint("usage: x\n  y\nwildpaper hack: error: no such company\n", ""), ["no such company"]);
        compare(grammar.readHelp("", "", 66).commands, null);
        compare(grammar.readHelp("{\"ok\":true,\"commands\":[]}", "", 0).error, "");
    }
}
