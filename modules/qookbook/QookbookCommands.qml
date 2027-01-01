import QtQuick
import "../platen/PlatenWords.js" as Words
import "QookbookMeals.js" as Meals

// What the command palette offers in Qookbook (Ctrl+/, or : as in vim). `short` is what you type after the
// colon, `words` also finds it. The pane itself is Platen's: PlatenPalette.
QtObject {
    id: rootQookbookCommands

    // QookbookBody
    required property var desk
    readonly property var recipe: desk.current
    readonly property bool isDraft: recipe !== null && recipe.draft

    readonly property var all: [
        { group: "Recipe", icon: "󰆓", short: "w", title: desk.listing ? "Save the shopping list in Logseq" : isDraft ? "Save the draft in Logseq" : "Save (only a draft needs it)", keys: "Ctrl+S", words: "write logseq keep", run: () => desk.save() },
        { group: "Recipe", icon: "󰃭", short: "plan", title: "Put it on a day", keys: "Ctrl+D", words: "day date week meal cook", run: () => desk.carry() },
        { group: "Recipe", icon: "󰏫", short: "e", title: "Open the page with…", keys: "Ctrl+O", words: "edit change platen logseq nvim heart mind", run: () => desk.chooseOpener() },
        { group: "Recipe", icon: "󰊓", short: "full", title: desk.large ? "Back to the shelves" : "Show it large, with its diagram", keys: "Ctrl+R", words: "big zoom steps shelf", run: () => desk.large = !desk.large && recipe !== null },
        { group: "Recipe", icon: "󰐕", short: "more", title: "For more people", key: "+", words: "portions double amounts", run: () => desk.more(1) },
        { group: "Recipe", icon: "󰍴", short: "less", title: "For fewer people", key: "−", words: "portions half amounts", run: () => desk.more(-1) },
        { group: "Recipe", icon: "󰍬", short: "tell", title: desk.talking ? "Back to the recipe" : desk.interview.talk ? "Go on with " + (desk.interview.title || "what you were telling") : "Tell a recipe that is written down nowhere", keys: "Ctrl+T", words: "interview memory ask talk new grandma", run: () => desk.talking ? desk.aside = "" : desk.toTalk() }
    ].concat(desk.interview.talk ? [
        { group: "Recipe", icon: "󰏫", short: "write", title: "Write down what you told", keys: "Ctrl+Enter", words: "draft finish done interview", run: () => desk.finishTalk() },
        { group: "Recipe", icon: "󰐕", short: "new", title: "Tell another recipe, this one waits", keys: "Ctrl+N", words: "interview start over", run: () => desk.newTalk() },
        { group: "Recipe", icon: "󰆴", short: "forget", title: "Throw away what you told", keys: "", words: "delete interview remove", run: () => desk.forgetTalk() }
    ] : [], [
        { group: "Week", icon: "󰸗", short: "week", title: desk.walking ? "Leave the week" : "Walk through the week", keys: "Ctrl+W", words: "meals planned calendar cooked", run: () => desk.walking ? desk.leave() : desk.walk(null) },
        { group: "Week", icon: "󰐕", short: "add", title: "Add a dish to " + Meals.short(desk.week + desk.dayAt) + ", " + Meals.MEALS[desk.mealAt], keys: desk.walking ? "A" : "", words: "another recipe beside choose", run: () => desk.choose() },
        { group: "Week", icon: "󰁔", short: "next", title: "The week after", keys: "Ctrl+→", words: "later", run: () => desk.week += 7 },
        { group: "Week", icon: "󰁍", short: "prev", title: "The week before", keys: "Ctrl+←", words: "earlier previous", run: () => desk.week -= 7 },
        { group: "Shopping", icon: "󰒚", short: "list", title: desk.listing ? "Back to the recipe" : "Shopping list for this week", keys: "Ctrl+L", words: "buy shop ingredients needed", run: () => desk.listing ? desk.aside = "" : desk.toList() },
        { group: "Shopping", icon: "󰆏", short: "copy", title: "Copy the shopping list", keys: "", words: "clipboard send phone buy", run: () => desk.copyList() },
        { group: "Shopping", icon: "󰐪", short: "print", title: "Print the shopping list", keys: "Ctrl+P", words: "paper buy", run: () => desk.askPrinter() }
    ], desk.filters.map((filter, at) => ({ group: "Shelves", icon: "󰈲", short: "", title: "Show " + filter.name, keys: "", words: "filter recipes", run: () => desk.show(at) })), [
        { group: "Shelves", icon: "󰒺", short: "sort", title: "Order: " + desk.orders[(desk.orderAt + 1) % desk.orders.length].name, keys: "Shift+Tab", words: "title quickest", run: () => desk.turnOrder() },
        { group: "Shelves", icon: "󰅖", short: "q", title: "Close Qookbook", keys: "Esc", words: "quit exit", run: () => desk.closeRequested() }
    ]).map(command => Object.assign(command, { detail: (command.short ? ":" + command.short : "") + (command.key ? "   or   " + command.key : "") }))

    // `key` is one the pane cannot draw: it splits `keys` at every plus.
    // What you typed after the colon comes first, so :w and Enter is enough.
    function find(text, level): var {
        const wanted = text.trim().replace(/^:/, "").toLowerCase();
        const typed = Words.fold(wanted).trim().split(" ");
        const exact = all.filter(command => wanted.length > 0 && command.short === wanted);

        return exact.concat(all.filter(command => !exact.includes(command) && typed.every(word => Words.fold(command.title + " " + command.short + " " + command.words).includes(" " + word))));
    }
}
