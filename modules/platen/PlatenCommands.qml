import QtQuick

// What the command palette offers. A command has a title, the keys that do the same, words it is
// also found by, and run(). needsSheet: not while a sheet is moving. stays: the palette stays
// open. searchOnly: too small for the list you see first.
QtObject {
    id: rootPlatenCommands

    required property var desk
    readonly property QtObject pt: desk.pt
    readonly property bool isToday: desk.service.note ? desk.service.note.id === "journal-" + Qt.formatDate(new Date(), "yyyy-MM-dd") : false

    readonly property var all: [
        { group: "Note", icon: "󰏫", title: "New note", keys: "", words: "empty blank plain sheet write", run: () => desk.newNoteRequested("plain") },
        { group: "Note", icon: "󰈙", title: "New note from a template…", keys: "", words: "sheet project meeting", level: "templates" },
        { group: "Note", icon: "󰃭", title: isToday ? "Back from the journal page" : "Go to the journal page", keys: "Ctrl+J", words: "today calendar day journal note", needsSheet: true, run: () => desk.journalRequested() },
        { group: "Note", icon: "󰆓", title: "Save to the journal and close", keys: "Ctrl+Enter", words: "file logseq done", needsSheet: true, run: () => desk.save() },
        { group: "Note", icon: "󰁅", title: "Move this note to the journal page", keys: "Ctrl+Shift+J", words: "put today", needsSheet: true, run: () => desk.moveRequested() },
        { group: "Note", icon: "󰁍", title: "Older note", keys: "Alt+PgUp", words: "previous last back draft", needsSheet: true, run: () => desk.stepRequested("older") },
        { group: "Note", icon: "󰁔", title: "Newer note", keys: "Alt+PgDn", words: "next forward draft", needsSheet: true, run: () => desk.stepRequested("newer") },
        { group: "Note", icon: "󰈙", title: "Change the sheet of this note", keys: "F7", words: "template browser paper project", needsSheet: true, run: () => desk.browse() },
        { group: "Note", icon: "󰈙", title: "Your drafts", keys: "Ctrl+D", words: "unsaved lost file throw away delete logseq", run: () => desk.showDrafts() },
        { group: "Note", icon: "󰅖", title: "Close, keep as a draft", keys: "Shift+Esc", words: "quit exit hide", run: () => desk.dismiss() },
        { group: "Books", icon: "󰂺", title: "Open your books", keys: "Ctrl+B", words: "shelf library covers reading finished", run: () => desk.showShelf("") },
        { group: "Books", icon: "󰗊", title: "Interview me about this book", keys: "", words: "ask questions note personal talk ai", needsSheet: true, hidden: !desk.pageName, run: () => desk.interviewRequested(desk.pageName) },
        { group: "Books", icon: "󰏫", title: "Fill in what is missing", keys: "", words: "book complete facts series isbn characters premise world themes ai", needsSheet: true, hidden: !desk.pageName, run: () => desk.fillPage() },
        { group: "Books", icon: "󰍉", title: "Find a book and start its page", keys: "", words: "new add search author", run: () => desk.findBook("") },
        { group: "Look", icon: "󰌵", title: "Lamp", keys: "F2", words: "light on off", detail: pt.lampOn ? "on" : "off", stays: true, run: () => desk.press(Qt.Key_F2) },
        { group: "Look", icon: "󰏘", title: "Paper", keys: "F3", words: "theme dark night graphite midnight blue sepia aged bloom colour color", detail: pt.paper, stays: true, run: () => desk.press(Qt.Key_F3) },
        { group: "Look", icon: "󰆾", title: "Cursor marks", keys: "F4", words: "caret red metal guide indicator", detail: pt.caret && pt.guide ? "red and metal" : pt.caret ? "red" : pt.guide ? "metal" : "none", stays: true, run: () => desk.press(Qt.Key_F4) },
        { group: "Look", icon: "󰗊", title: "Calendar language", keys: "F8", words: "english polish french polski", detail: pt.calendarLanguage, stays: true, run: () => desk.press(Qt.Key_F8) },
        { group: "Look", icon: "󰝚", title: "Sound", keys: "F9", words: "typewriter wayvibes off mute quiet noise audio", detail: pt.sound, stays: true, run: () => desk.nextSound() },
        { group: "Look", icon: "󰝚", title: "Another typewriter", keys: "", words: "sound pack machine lincoln olympia", detail: desk.sounds ? desk.sounds.pack : "", stays: true, searchOnly: true, run: () => desk.nextPack() },
        { group: "Look", icon: "󰝚", title: "Louder typewriter", keys: "", words: "sound volume up", detail: pt.soundVolume + "%", stays: true, searchOnly: true, run: () => desk.turnSound(10) },
        { group: "Look", icon: "󰝚", title: "Quieter typewriter", keys: "", words: "sound volume down", detail: pt.soundVolume + "%", stays: true, searchOnly: true, run: () => desk.turnSound(-10) },
        knob("Darker paper outside the light", "F5", "dim unlit brightness", pt.shadeBrightness + "%", Qt.Key_F5, Qt.NoModifier),
        knob("Brighter paper outside the light", "F6", "unlit brightness", pt.shadeBrightness + "%", Qt.Key_F6, Qt.NoModifier),
        knob("More lit lines", "Ctrl+PgUp", "light lamp", pt.litLines, Qt.Key_PageUp, Qt.ControlModifier),
        knob("Fewer lit lines", "Ctrl+PgDn", "light lamp less", pt.litLines, Qt.Key_PageDown, Qt.ControlModifier),
        knob("Wider light cone", "Alt+→", "lamp", pt.coneWidth + "°", Qt.Key_Right, Qt.AltModifier),
        knob("Narrower light cone", "Alt+←", "lamp", pt.coneWidth + "°", Qt.Key_Left, Qt.AltModifier),
        knob("Longer light cone", "Alt+↑", "lamp", pt.coneLength + " px", Qt.Key_Up, Qt.AltModifier),
        knob("Shorter light cone", "Alt+↓", "lamp", pt.coneLength + " px", Qt.Key_Down, Qt.AltModifier),
        { group: "Help", icon: "󰋖", title: "Show every key", keys: "F1", words: "help shortcuts keyboard", run: () => desk.help.shown = true }
    ]

    function knob(title, keys, words, detail, key, modifiers): var {
        return { group: "Look", icon: "󰌵", title: title, keys: keys, words: words, detail: String(detail), stays: true, searchOnly: true, run: () => desk.press(key, modifiers) };
    }

    function sheets(prefix): var {
        const templates = desk.templates;

        return templates.names.map(name => {
            const sheet = templates.all[name];
            const isBook = sheet.header && sheet.header.type === "book";

            return {
                group: "Templates", icon: "󰈙", title: prefix + (sheet.title || name), keys: "",
                detail: isBook ? "finds the book first" : [].concat(sheet.tags || []).join(" "),
                words: [name].concat(sheet.search || [], sheet.tags || []).join(" "),
                run: () => isBook ? desk.findBook("") : desk.newNoteRequested(name)
            };
        });
    }

    function fold(text): string {
        return String(text).toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/ł/g, "l");
    }

    // 0 is no match. Every typed word has to be somewhere; the title counts most.
    function score(command, query): int {
        const title = fold(command.title);
        const titleWords = title.split(/[^a-z0-9]+/).filter(word => word);
        const others = fold(command.words + " " + command.group).split(/[^a-z0-9]+/);
        let sum = title.startsWith(query) ? 20 : 0;

        for (const word of query.split(/\s+/)) {
            if (titleWords.some(own => own.startsWith(word)))
                sum += 6;
            else if (title.includes(word))
                sum += 3;
            else if (others.some(own => own.startsWith(word)))
                sum += 1;
            else
                // nn: New note
                return word === query && word.length > 1 && titleWords.map(own => own[0]).join("").startsWith(word) ? 4 : 0;
        }
        return sum;
    }

    function find(text, level): var {
        const query = fold(text).trim();
        const words = text.trim();

        if (level === "templates")
            return rank(sheets(""), query);
        if (!query)
            return all.filter(command => !command.searchOnly && !command.hidden);
        // Whatever it is, it may be a book.
        return rank(all.filter(command => !command.hidden).concat(sheets("New note: ")), query).concat([
            { group: "Books", icon: "󰂺", title: "Look for “" + words + "” in your books", keys: "", run: () => desk.showShelf(words) },
            { group: "Books", icon: "󰍉", title: "Start a page for the book “" + words + "”", keys: "", run: () => desk.findBook(words) }
        ]);
    }

    function rank(commands, query): var {
        if (!query)
            return commands;
        return commands.map((command, at) => ({ command: command, at: at, score: score(command, query) }))
            .filter(entry => entry.score > 0)
            .sort((a, b) => b.score - a.score || a.at - b.at)
            .map(entry => entry.command);
    }
}
