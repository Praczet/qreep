import QtQuick
import QtTest
import "../modules/kip"

TestCase {
    name: "KipCommands"

    KipCommands {
        id: kip
    }

    function test_recipe_takes_a_link_and_recipes_needs_nothing() {
        compare(kip.parse("/recipe https://x.y/a-b").argument, "https://x.y/a-b");
        compare(kip.parse("/recipe https://x.y/a-b").command.kind, "recipe");
        compare(kip.parse("/recipe Soup\n2 onions\nBoil  them.").argument, "Soup\n2 onions\nBoil  them.");
        compare(kip.parse("/recipes").mode, "ready");
        compare(kip.parse("/recipes onion garlic").command.kind, "recipes");
        compare(kip.parse("/recipes onion garlic").argument, "onion garlic");
    }

    function test_books_needs_no_words() {
        for (const text of ["/books", "/shelf"]) {
            compare(kip.parse(text).mode, "ready");
            compare(kip.parse(text).command.kind, "books");
        }
        compare(kip.parse("/books will wight").argument, "will wight");
    }

    function test_book_takes_any_title() {
        for (const text of ["/book curs of chalon bujold", "/bk curs of chalon bujold"]) {
            const parsed = kip.parse(text);

            compare(parsed.mode, "ready");
            compare(parsed.command.kind, "book");
            compare(parsed.argument, "curs of chalon bujold");
        }
    }

    function test_modes_data() {
        return [
            { tag: "nothing typed", input: "   ", mode: "idle" },
            { tag: "plain text searches apps", input: "firefox", mode: "plain" },
            { tag: "slash lists commands", input: "/", mode: "palette" },
            { tag: "half a command", input: "/tim", mode: "candidate" },
            { tag: "command without argument", input: "/help", mode: "ready" },
            { tag: "command with argument", input: "/rg TODO", mode: "ready" },
            { tag: "unknown command", input: "/zzzz", mode: "unknown" },
            { tag: "unknown command with argument", input: "/zzzz x", mode: "unknown" }
        ];
    }

    function test_modes(data) {
        compare(kip.parse(data.input).mode, data.mode);
    }

    function test_flags_leave_the_argument() {
        const parsed = kip.parse("/rg SUPER+TAB --t=rust --nonsense");
        compare(parsed.argument, "SUPER+TAB");
        compare(Object.keys(parsed.flags).length, 1);
        compare(parsed.unknownFlags, ["--nonsense"]);
        compare(parsed.flagRanges.length, 2);
    }

    function test_commands_without_flags_keep_dashes_as_text() {
        compare(kip.parse("/ask what does --foo do").argument, "what does --foo do");
    }

    function test_names_and_aliases_are_unique() {
        const seen = {};
        for (const command of kip.commands) {
            for (const name of [command.name].concat(command.aliases)) {
                verify(seen[name] === undefined, name + " belongs to both " + seen[name] + " and " + command.name);
                seen[name] = command.name;
            }
        }
    }

    function test_every_command_is_found_by_name_and_alias() {
        for (const command of kip.commands) {
            for (const name of [command.name].concat(command.aliases))
                compare(kip.find(name).name, command.name);
        }
    }

    function test_typos_get_a_suggestion() {
        compare(kip.suggest("tiemr").name, "timer");
        compare(kip.suggest("qqqqqqqqqq"), null);
    }
}
