import QtQuick
import "PlatenWords.js" as Words
import "../dashboard/features/books" as Books
import "../../components"
import "../kip"

// The book browser: covers standing on shelves, and the chosen one beside them. Type to
// search, Enter asks what its page opens with: the paper, or anything KIP offers.
Rectangle {
    id: rootPlatenShelf

    required property QtObject pt
    required property QtObject library
    property bool shown: false
    // In a window or page of its own, which decides when it goes away.
    property bool standalone: false
    property string modeHint: ""
    // Laid out like Triage's page: the filters as big numbers, a card for the shelves, a card for
    // the book, and nothing around them.
    property bool paged: false
    // QreepEntrance, for the page. Slots: numbers, shelves, book, footer.
    property QtObject entrance: null
    readonly property int cardsY: paged ? 150 : 0
    readonly property int cardsHeight: height - cardsY - (paged ? 62 : 0)
    readonly property int sideCardWidth: 380
    // The year in numbers, under the shelves of the page when two boards still fit above it.
    readonly property int statsHeight: paged && cardsHeight > 860 ? 156 : 0
    readonly property int shelvesHeight: cardsHeight - (statsHeight ? statsHeight + 20 : 0)
    property int selected: 0
    // Kept while the list changes under it.
    property string selectedPage: ""
    property int filterAt: 0
    readonly property int orderAt: Math.max(0, orders.findIndex(order => order.name === pt.shelfOrder))
    readonly property int groupAt: Math.max(0, groups.findIndex(group => group.name === pt.shelfGroup))

    readonly property var filters: [
        { name: "all", test: () => true },
        { name: "reading", test: book => book.status === "in-progress" || book.status === "reading" },
        { name: "to read", test: book => book.status === "to-read" },
        // One you are in again was finished too.
        { name: "finished", test: book => book.status === "finished" || book.history.length > 0 },
        // Finished, and not one word of your own on the page.
        { name: "without my notes", test: book => book.status === "finished" && book.stub }
    ]
    readonly property var orders: [
        { name: "lately read", compare: (a, b) => turn(a) - turn(b) || b.finished.localeCompare(a.finished) || byTitle(a, b) },
        { name: "title", compare: (a, b) => byTitle(a, b) },
        { name: "author", compare: (a, b) => byText(surname(a), surname(b)) || inSeries(a, b) },
        { name: "series", compare: (a, b) => byText(a.series, b.series) || inSeries(a, b) },
        { name: "rating", compare: (a, b) => b.rating - a.rating || byTitle(a, b) }
    ]
    // key: what sorts the groups, title: what stands above them.
    readonly property var groups: [
        { name: "none", of: () => ({ key: "", title: "" }), compare: () => 0 },
        // A book you read twice stands in both months.
        { name: "date", all: book => months(book), compare: (a, b) => b.key.localeCompare(a.key) },
        { name: "series", of: book => ({ key: book.series, title: book.series || "On their own" }), compare: (a, b) => byText(a.key, b.key) },
        { name: "author", of: book => ({ key: surname(book), title: book.author.split(",")[0] || "Unknown author" }), compare: (a, b) => byText(a.key, b.key) || a.title.localeCompare(b.title) }
    ]
    // page -> { facts, lines }: what the search reads, folded once.
    readonly property var folded: fold(library.books)
    readonly property var typed: Words.fold(input.text).trim().split(" ").filter(word => word.length > 0)
    readonly property var answer: search(library.books, typed)
    readonly property var matching: answer.books
    // The chosen book's lines with what you typed, and which of them Enter goes to.
    readonly property var hits: current && answer.hits[current.page] || []
    property int hitAt: 0
    readonly property var grouped: arrange(matching.filter(filters[filterAt].test))
    readonly property bool stacked: pt.shelfStacks && groups[groupAt].name !== "none"
    // The stack that was opened, by its id. It closes by itself when nothing of it is left.
    property string openedStack: ""
    readonly property var shelves: {
        if (!stacked)
            return grouped;
        const one = grouped.find(shelf => shelf.id === openedStack);

        return one ? [one] : [{ id: "", title: "", books: grouped.reduce((all, shelf) => all.concat(shelf.key && shelf.books.length > 1 ? [stackOf(shelf)] : shelf.books), []) }];
    }
    readonly property bool isInStack: stacked && shelves.length === 1 && shelves[0].id !== ""
    readonly property var results: shelves.reduce((all, shelf) => all.concat(shelf.books), [])
    // What the list shows: a heading, or one board of books with the place of its first.
    readonly property var boards: cut(shelves, perRow)
    readonly property var current: results[selected] || null
    readonly property int perRow: Math.max(1, Math.floor((paged ? width - sideCardWidth - 28 - 60 : side.x - 56) / cellWidth))

    readonly property int cellWidth: 168
    // Titles on the cloth bindings, whatever the theme.
    readonly property color gildingColor: "#f0dfb8"

    // The calendar is open for the chosen book.
    property bool isPicking: false
    property string message: ""
    property bool isError: false

    // line: where in the page to go, or empty
    signal chosen(string page, string line)
    // With something else than Platen: an entry of KipTheme.markdownOpeners.
    signal openRequested(var option, string path)
    // For the settings, so the shelf looks the same next time.
    signal looked(string key, var value)
    signal wanted(string title)
    signal interviewWanted(string page)
    signal closed
    signal modeToggleRequested

    radius: 14
    color: pt.helpColor
    border.color: pt.helpLineColor
    opacity: shown ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        NumberAnimation {
            duration: rootPlatenShelf.pt.fadeDuration
        }
    }

    onSelectedPageChanged: {
        isPicking = false;
        hitAt = 0;
    }
    onAnswerChanged: hitAt = 0
    onResultsChanged: {
        const at = results.findIndex(book => book.page === selectedPage);

        select(at >= 0 ? at : 0);
    }

    function turn(book): int {
        return book.status === "in-progress" || book.status === "reading" ? 0 : book.status === "finished" ? 1 : 2;
    }

    function byTitle(a, b): int {
        return a.title.replace(/^(the|a|an) /i, "").localeCompare(b.title.replace(/^(the|a|an) /i, ""));
    }

    // Without a name goes last.
    function byText(a, b): int {
        return (a ? 0 : 1) - (b ? 0 : 1) || a.localeCompare(b);
    }

    function inSeries(a, b): int {
        return byText(a.series, b.series) || Number(a.volume) - Number(b.volume) || a.finished.localeCompare(b.finished) || byTitle(a, b);
    }

    function surname(book): string {
        const names = book.author.split(",")[0].trim().split(/\s+/);

        return names[names.length - 1] || "";
    }

    function months(book): var {
        const found = Array.from(new Set(book.history.map(time => time.date.slice(0, 7)))).map(key => ({
                    key: key,
                    title: key.length < 7 ? key + ", some month" : Qt.locale("en_GB").toString(new Date(Number(key.slice(0, 4)), Number(key.slice(5, 7)) - 1, 1), "MMMM yyyy")
                }));

        if (turn(book) === 0)
            found.push({ key: "9999", title: "Reading now" });
        if (found.length === 0)
            found.push(book.status === "finished" ? { key: "0001", title: "Finished, no date" } : { key: "0000", title: "To read" });
        return found;
    }

    // "2nd time  ·  before: 2026-03-02 audio". Empty for a book you read once.
    function timesBefore(book): string {
        const before = turn(book) === 0 ? book.history : book.history.slice(0, -1);
        const count = before.length + 1;

        if (before.length === 0)
            return "";
        return (count === 2 ? "2nd" : count === 3 ? "3rd" : count + "th") + " time  ·  before: " + before.slice().reverse().map(time => (time.date + " " + time.medium).trim()).join(", ");
    }

    function arrange(books): var {
        const group = groups[groupAt];
        // Inside a series only its own order makes sense.
        const compare = group.name === "series" ? inSeries : orders[orderAt].compare;
        const found = new Map();

        for (const book of books) {
            for (const place of group.all ? group.all(book) : [group.of(book)]) {
                const id = place.key + "\n" + place.title;

                if (!found.has(id))
                    found.set(id, { id: id, key: place.key, title: place.title, books: [] });
                found.get(id).books.push(book);
            }
        }
        const list = Array.from(found.values()).sort(group.compare);

        list.forEach(shelf => shelf.books.sort(compare));
        return list;
    }

    // Looks like a book to the shelf, and holds the real ones.
    function stackOf(shelf): var {
        const books = shelf.books;
        const all = key => Array.from(new Set(books.map(book => book[key]).filter(value => value)));
        const rated = books.filter(book => book.rating > 0);
        const finished = books.filter(book => book.status === "finished").length;
        const authors = Array.from(new Set(books.map(book => book.author.split(",")[0])));
        // Room for two digits, or for the longest number, so the titles line up. None when nothing is numbered.
        const numbers = books.some(book => book.volume) ? Math.max(2, ...books.map(book => String(book.volume || "").length)) : 0;

        return {
            page: "stack\n" + shelf.id, stack: shelf.id, books: books, title: shelf.title, series: "", volume: "", year: "", cover: "", stub: false,
            author: authors.length < 3 ? authors.join(", ") : authors.length + " authors",
            medium: all("medium").join(" + "), rating: rated.length ? Math.round(rated.reduce((sum, book) => sum + book.rating, 0) / rated.length * 2) / 2 : 0,
            status: books.length + " books  ·  " + finished + " finished", finished: "", history: [],
            takeaway: books.map(book => (numbers ? String(book.volume || "").padEnd(numbers + 1) : "") + book.title).join("\n")
        };
    }

    function pick() {
        if (!current || current.stack)
            return;
        // Of a book you are in again, finished is the time before.
        picker.open(current.status === "finished" ? current.finished : "");
        isPicking = true;
    }

    // A talk about the chosen book, for the notes you did not write.
    function interview() {
        if (!current || current.stack)
            return;
        if (current.status === "to-read") {
            tell("You have not read this one yet.", false);
            return;
        }
        putAway();
        interviewWanted(current.page);
    }

    function mark(date, correct) {
        isPicking = false;
        library.finish(current.page, date, pt.bookStatus, correct === true);
    }

    function again() {
        if (!current || current.stack)
            return;
        if (current.status === "finished")
            library.again(current.page, pt.bookStatus);
        else
            tell("Only a finished book can start again. Ctrl+F: finished it.", false);
    }

    function tell(text, error) {
        message = text;
        isError = error;
        if (text.length > 0 && !error)
            messageTimer.restart();
        else
            messageTimer.stop();
    }

    Timer {
        id: messageTimer

        interval: 5000
        onTriggered: rootPlatenShelf.message = ""
    }

    Connections {
        target: rootPlatenShelf.library

        function onMarked(text, isError) {
            rootPlatenShelf.tell(text, isError);
        }
    }

    function leaveStack() {
        const id = openedStack;

        openedStack = "";
        select(results.findIndex(book => book.stack === id));
    }

    function cut(list, width): var {
        const rows = [];
        let first = 0;

        for (const shelf of list) {
            if (shelf.title)
                rows.push({ title: shelf.title, count: shelf.books.length, books: [], first: first });
            for (let at = 0; at < shelf.books.length; at += width)
                rows.push({ title: "", count: 0, books: shelf.books.slice(at, at + width), first: first + at });
            first += shelf.books.length;
        }
        return rows;
    }

    // Up and down keep the column where the other board is long enough.
    function climb(steps) {
        const rows = boards.filter(board => board.books.length > 0);
        const at = rows.findIndex(board => selected >= board.first && selected < board.first + board.books.length);

        if (at < 0)
            return;
        const target = rows[Math.max(0, Math.min(at + steps, rows.length - 1))];

        select(target.first + Math.min(selected - rows[at].first, target.books.length - 1));
    }

    function reveal() {
        const at = boards.findIndex(board => selected >= board.first && selected < board.first + board.books.length);

        if (at < 0)
            return;
        list.positionViewAtIndex(at, ListView.Contain);
        // With its heading, when it is the first board under it.
        if (at > 0 && boards[at - 1].title)
            list.positionViewAtIndex(at - 1, ListView.Contain);
    }

    function fold(books): var {
        const all = {};

        for (const book of books)
            all[book.page] = {
                facts: Words.fold([book.title, book.author, book.series, book.tags, book.medium, book.year].join(" ")),
                lines: (book.notes || []).map(note => Words.fold(note.text))
            };
        return all;
    }

    // A word belongs to the book's facts, or else to its notes: all such words in one line.
    // One or two letters are in every note, so those only look at the facts.
    function search(books, words): var {
        const hits = {};
        const matching = books.filter(book => {
            const own = folded[book.page];
            const rest = words.filter(word => !own.facts.includes(word));

            if (rest.length === 0)
                return true;
            if (rest.some(word => word.length < 3))
                return false;
            const lines = book.notes.filter((note, at) => rest.every(word => own.lines[at].includes(" " + word)));

            if (lines.length > 0)
                hits[book.page] = lines;
            return lines.length > 0;
        });

        return { books: matching, hits: hits };
    }

    function select(index) {
        selected = Math.max(0, Math.min(index, results.length - 1));
        selectedPage = results[selected] ? results[selected].page : "";
        Qt.callLater(reveal);
    }

    function open(query) {
        openWith.close();
        input.text = query;
        isPicking = false;
        tell("", false);
        filterAt = 0;
        openedStack = "";
        selectedPage = "";
        select(0);
        library.load();
        shown = true;
        input.forceActiveFocus();
    }

    // Where you are, for the same shelf in another frame.
    function place(): var {
        return { query: input.text, filterAt: filterAt, openedStack: openedStack, page: selectedPage };
    }

    function goTo(place) {
        filterAt = place.filterAt;
        openedStack = place.openedStack;
        select(results.findIndex(book => book.page === place.page));
    }

    function shownAt(slot): real {
        return entrance ? entrance.shown(slot) : 1;
    }

    function riseAt(slot): real {
        return entrance ? entrance.rise(slot) : 0;
    }

    function putAway() {
        if (!standalone)
            shown = false;
    }

    function close() {
        putAway();
        closed();
    }

    function take() {
        if (current && current.stack) {
            openedStack = current.stack;
            select(0);
        } else if (current) {
            openWith.page = current.page;
            openWith.line = hits[hitAt] ? hits[hitAt].text : "";
            openWith.path = current.path;
            openWith.open();
        } else if (input.text.trim().length > 0) {
            putAway();
            wanted(input.text.trim());
        }
    }

    function stars(rating): string {
        return rating > 0 ? "★".repeat(Math.floor(rating)) + (rating % 1 ? "½" : "") : "";
    }

    component Small: Text {
        color: rootPlatenShelf.pt.helpTextColor
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.pixelSize: 15
    }

    component Caps: Text {
        color: rootPlatenShelf.pt.helpKeyColor
        textFormat: Text.PlainText
        font.family: rootPlatenShelf.pt.calendarCapsFamily
        font.letterSpacing: 2
    }

    // The picture, or a cloth binding with the title on it.
    component Cover: Item {
        id: cover

        required property var book
        readonly property string file: rootPlatenShelf.library.coverOf(book)
        readonly property bool ready: picture.status === Image.Ready

        Image {
            id: picture

            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            width: ready ? Math.min(parent.width, parent.height * implicitWidth / implicitHeight) : parent.width
            height: ready ? width * implicitHeight / implicitWidth : parent.height
            source: cover.file ? "file://" + cover.file.split("/").map(encodeURIComponent).join("/") : ""
            sourceSize.width: 420
            asynchronous: true
            mipmap: true

            readonly property bool ready: status === Image.Ready
        }
        Rectangle {
            anchors.fill: parent
            visible: !cover.ready
            // Books of one series are bound alike.
            color: Qt.hsva(cover.book ? Array.from(cover.book.series || cover.book.title).reduce((sum, letter) => (sum * 31 + letter.charCodeAt(0)) % 997, 7) / 997 : 0, 0.45, 0.36, 1)

            Rectangle {
                anchors.fill: parent
                anchors.margins: 9
                color: "transparent"
                border.color: rootPlatenShelf.gildingColor
                opacity: 0.5
            }
            Caps {
                anchors.fill: parent
                anchors.margins: 18
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.Wrap
                fontSizeMode: Text.Fit
                minimumPixelSize: 12
                color: rootPlatenShelf.gildingColor
                font.pixelSize: 30
                text: cover.book ? cover.book.title.toUpperCase() : ""
            }
        }
    }

    // All that is drawn; it softens while you choose what opens a book.
    Item {
        id: sheet

        anchors.fill: parent
        layer.enabled: openWith.showing
        layer.effect: QySoften {
            amount: openWith.presence
        }

        PlatenShelfCard {
            shelf: rootPlatenShelf
            slot: 1
            width: parent.width - rootPlatenShelf.sideCardWidth - 28
            height: rootPlatenShelf.shelvesHeight
        }
        PlatenShelfCard {
            id: stats

            shelf: rootPlatenShelf
            slot: 1
            startY: rootPlatenShelf.cardsY + rootPlatenShelf.shelvesHeight + 20
            width: parent.width - rootPlatenShelf.sideCardWidth - 28
            height: rootPlatenShelf.statsHeight
            visible: height > 0

            Loader {
                anchors.fill: parent
                anchors.margins: 24
                anchors.leftMargin: 30
                anchors.rightMargin: 30
                active: stats.visible

                sourceComponent: Books.BooksStats {
                    theme: rootPlatenShelf.pt.qreep
                    books: rootPlatenShelf.library.books
                    wide: true
                    yearCount: 2
                    // The colours of the labels on the shelf.
                    mediumColors: ({ audio: "#e0a13c", ebook: "#7fb2c9", book: "#a9b97c", other: "#b9b0a0" })
                }
            }
        }
        PlatenShelfCard {
            shelf: rootPlatenShelf
            slot: 2
            x: parent.width - width
            width: rootPlatenShelf.sideCardWidth
        }
        Rectangle {
            x: 30
            y: input.y - 10
            width: rootPlatenShelf.perRow * rootPlatenShelf.cellWidth
            height: input.height + 20
            radius: height / 2
            visible: rootPlatenShelf.paged
            opacity: rootPlatenShelf.shownAt(1)
            color: rootPlatenShelf.pt.helpLineColor
            border.color: rootPlatenShelf.pt.printSpotColor
        }

        TextInput {
            id: input

            readOnly: rootPlatenShelf.isPicking
            opacity: rootPlatenShelf.shownAt(1)
            x: rootPlatenShelf.paged ? 52 : 32
            y: rootPlatenShelf.cardsY + (rootPlatenShelf.paged ? 32 + rootPlatenShelf.riseAt(1) : 26)
            width: rootPlatenShelf.paged ? rootPlatenShelf.perRow * rootPlatenShelf.cellWidth - 44 : side.x - 64 - (mode.visible ? mode.width + 20 : 0)
            color: rootPlatenShelf.pt.helpKeyColor
            selectionColor: rootPlatenShelf.pt.selectionColor
            font.family: rootPlatenShelf.pt.fontFamily
            font.pixelSize: rootPlatenShelf.paged ? 22 : 28
            clip: true

            Keys.onPressed: event => {
                const shelf = rootPlatenShelf;
                const isCtrl = (event.modifiers & Qt.ControlModifier) !== 0;

                event.accepted = true;
                if (shelf.isPicking) {
                    if (event.key === Qt.Key_Escape || (event.key === Qt.Key_F && isCtrl))
                        shelf.isPicking = false;
                    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                        shelf.mark(picker.iso, isCtrl && shelf.current.status === "finished");
                    else if (event.key === Qt.Key_Backspace && shelf.current.status === "finished")
                        shelf.mark("");
                    else
                        picker.handleKey(event);
                    return;
                }
                if (event.key === Qt.Key_F && isCtrl)
                    shelf.pick();
                else if (event.key === Qt.Key_R && isCtrl)
                    shelf.again();
                else if (event.key === Qt.Key_T && isCtrl)
                    shelf.interview();
                else if (event.key === Qt.Key_Escape && shelf.isInStack)
                    shelf.leaveStack();
                else if (event.key === Qt.Key_Escape || (event.key === Qt.Key_B && isCtrl))
                    shelf.close();
                else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && isCtrl && shelf.standalone)
                    shelf.modeToggleRequested();
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                    shelf.take();
                else if (event.key === Qt.Key_Right && !isCtrl)
                    shelf.select(shelf.selected + 1);
                else if (event.key === Qt.Key_Left && !isCtrl)
                    shelf.select(shelf.selected - 1);
                else if (event.key === Qt.Key_Down && isCtrl)
                    shelf.hitAt = Math.min(shelf.hitAt + 1, Math.max(0, shelf.hits.length - 1));
                else if (event.key === Qt.Key_Up && isCtrl)
                    shelf.hitAt = Math.max(0, shelf.hitAt - 1);
                else if (event.key === Qt.Key_Down)
                    shelf.climb(1);
                else if (event.key === Qt.Key_Up)
                    shelf.climb(-1);
                else if (event.key === Qt.Key_PageDown)
                    shelf.climb(3);
                else if (event.key === Qt.Key_PageUp)
                    shelf.climb(-3);
                else if (event.key === Qt.Key_Tab)
                    shelf.filterAt = (shelf.filterAt + 1) % shelf.filters.length;
                else if (event.key === Qt.Key_Backtab)
                    shelf.looked("shelfOrder", shelf.orders[(shelf.orderAt + 1) % shelf.orders.length].name);
                else if (event.key === Qt.Key_S && isCtrl)
                    shelf.looked("shelfStacks", !shelf.pt.shelfStacks);
                else if (event.key === Qt.Key_G && isCtrl)
                    shelf.looked("shelfGroup", shelf.groups[(shelf.groupAt + 1) % shelf.groups.length].name);
                else
                    event.accepted = false;
            }

            Text {
                visible: input.text.length === 0
                text: "Your books and notes"
                color: rootPlatenShelf.pt.helpTextColor
                opacity: 0.55
                font: input.font
            }
        }

        Small {
            id: mode

            x: side.x - 28 - width - 20
            y: 34
            visible: text.length > 0 && !rootPlatenShelf.paged
            text: rootPlatenShelf.modeHint

            MouseArea {
                anchors.fill: parent
                onClicked: rootPlatenShelf.modeToggleRequested()
            }
        }

        // The page's filters: a number each, straight on the wallpaper.
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: rootPlatenShelf.riseAt(0)
            spacing: 80
            visible: rootPlatenShelf.paged
            opacity: rootPlatenShelf.shownAt(0)

            Repeater {
                model: rootPlatenShelf.paged ? rootPlatenShelf.filters : []

                Item {
                    id: headline

                    required property var modelData
                    required property int index
                    readonly property bool isChosen: index === rootPlatenShelf.filterAt
                    readonly property int count: rootPlatenShelf.matching.filter(modelData.test).length

                    width: Math.max(number.implicitWidth, caption.implicitWidth)
                    height: 116
                    opacity: isChosen ? 1 : 0.66

                    Text {
                        id: number

                        anchors.horizontalCenter: parent.horizontalCenter
                        color: rootPlatenShelf.pt.helpKeyColor
                        font.pixelSize: 64
                        font.weight: Font.Light
                        text: rootPlatenShelf.entrance ? rootPlatenShelf.entrance.count(headline.count, 0) : headline.count
                    }
                    Text {
                        id: caption

                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 80
                        color: rootPlatenShelf.pt.helpKeyColor
                        font.pixelSize: 16
                        text: headline.modelData.name
                    }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 104
                        width: 22
                        height: 3
                        radius: 1.5
                        visible: headline.isChosen
                        color: rootPlatenShelf.pt.printSpotColor
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: rootPlatenShelf.filterAt = headline.index
                    }
                }
            }
        }

        Row {
            id: chips

            x: 32
            y: 78
            spacing: 26
            visible: !rootPlatenShelf.paged

            Repeater {
                model: rootPlatenShelf.filters

                Caps {
                    required property var modelData
                    required property int index

                    text: modelData.name.toUpperCase() + "  " + rootPlatenShelf.matching.filter(modelData.test).length
                    font.pixelSize: 20
                    opacity: index === rootPlatenShelf.filterAt ? 1 : 0.45

                    Rectangle {
                        y: parent.height + 1
                        width: parent.width - 2
                        height: 2
                        color: rootPlatenShelf.pt.printSpotColor
                        visible: parent.index === rootPlatenShelf.filterAt
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: rootPlatenShelf.filterAt = parent.index
                    }
                }
            }
        }

        ListView {
            id: list

            x: rootPlatenShelf.paged ? 30 : 32
            y: rootPlatenShelf.paged ? rootPlatenShelf.cardsY + 88 + rootPlatenShelf.riseAt(1) : 124
            width: rootPlatenShelf.perRow * rootPlatenShelf.cellWidth
            height: rootPlatenShelf.paged ? rootPlatenShelf.shelvesHeight - 88 - 20 : parent.height - y - 56
            opacity: rootPlatenShelf.shownAt(1)
            clip: true
            model: rootPlatenShelf.visible ? rootPlatenShelf.boards : []
            boundsBehavior: Flickable.StopAtBounds
            // Few enough to keep, and then every height is known.
            cacheBuffer: 20000

            delegate: Item {
                id: board

                required property var modelData

                width: list.width
                height: modelData.title ? 52 : modelData.books.some(book => book.stack) ? 312 : 282

                Caps {
                    y: 16
                    width: parent.width - 20
                    elide: Text.ElideRight
                    visible: text.length > 0
                    font.pixelSize: 24
                    text: board.modelData.title ? board.modelData.title.toUpperCase() + "  " + board.modelData.count : ""
                }

                // Unbroken from one book to the next.
                Rectangle {
                    y: 234
                    width: board.modelData.books.length * rootPlatenShelf.cellWidth
                    height: 7
                    gradient: Gradient {
                        GradientStop { position: 0; color: "#6b5138" }
                        GradientStop { position: 1; color: "#2e2218" }
                    }
                }

                Repeater {
                    model: board.modelData.books

                    Item {
                        id: cell

                        required property var modelData
                        required property int index
                        readonly property int place: board.modelData.first + index
                        readonly property bool isSelected: place === rootPlatenShelf.selected

                        x: index * width
                        width: rootPlatenShelf.cellWidth
                        height: board.height

                        // The rest of a stack looks out from behind its first book.
                        Repeater {
                            model: cell.modelData.stack ? cell.modelData.books.slice(1, 4).reverse() : []

                            Cover {
                                required property var modelData
                                required property int index
                                readonly property int depth: Math.min(3, cell.modelData.books.length - 1) - index

                                x: 8 + depth * 9
                                y: front.y + front.height - height - depth * 9
                                width: front.width
                                height: front.height
                                book: modelData
                                opacity: front.opacity

                                Rectangle {
                                    anchors.fill: parent
                                    color: "black"
                                    opacity: 0.16 * parent.depth
                                }
                            }
                        }
                        Cover {
                            id: front

                            x: cell.modelData.stack ? 8 : 12
                            y: (cell.isSelected ? 4 : 14) + 220 - height
                            width: cell.modelData.stack ? 122 : 144
                            height: cell.modelData.stack ? 190 : 220
                            book: cell.modelData.stack ? cell.modelData.books[0] : cell.modelData
                            opacity: cell.isSelected || cell.modelData.stack ? 1 : 0.86

                            Behavior on y {
                                NumberAnimation {
                                    duration: 110
                                    easing.type: Easing.OutCubic
                                }
                            }
                        }
                        Rectangle {
                            x: 12
                            y: 234
                            width: 144
                            height: 3
                            color: rootPlatenShelf.pt.printSpotColor
                            visible: cell.isSelected
                        }
                        PlatenFormat {
                            pt: rootPlatenShelf.pt
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 243
                            medium: cell.modelData.medium
                        }
                        Rectangle {
                            anchors.right: front.right
                            anchors.bottom: front.bottom
                            anchors.margins: -6
                            width: 34
                            height: 34
                            radius: 17
                            // A stack's books, or the lines found in one book.
                            readonly property int count: (cell.modelData.stack ? cell.modelData.books : rootPlatenShelf.answer.hits[cell.modelData.page] || []).length

                            visible: count > 0
                            color: rootPlatenShelf.pt.printSpotColor

                            Caps {
                                anchors.centerIn: parent
                                font.pixelSize: 21
                                color: rootPlatenShelf.pt.onSpotColor
                                font.letterSpacing: 0
                                text: parent.count
                            }
                        }
                        Caps {
                            y: 273
                            width: parent.width - 8
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            visible: !!cell.modelData.stack
                            font.pixelSize: 18
                            font.letterSpacing: 1
                            text: cell.modelData.title.toUpperCase()
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (cell.isSelected)
                                    rootPlatenShelf.take();
                                else
                                    rootPlatenShelf.select(cell.place);
                            }
                        }
                    }
                }
            }
        }

        Small {
            x: 32
            y: list.y + 16
            opacity: rootPlatenShelf.shownAt(1)
            width: list.width
            visible: rootPlatenShelf.results.length === 0
            wrapMode: Text.Wrap
            elide: Text.ElideNone
            font.pixelSize: 18
            color: rootPlatenShelf.library.error ? rootPlatenShelf.pt.messageErrorColor : rootPlatenShelf.pt.helpKeyColor
            text: rootPlatenShelf.library.error ? rootPlatenShelf.library.error + " Close and open the shelf to try again."
                : rootPlatenShelf.library.loading ? "Fetching the books…"
                : input.text.trim() ? "Not on your shelf, and not in your notes. Enter looks for it as a new book."
                : "No books here."
        }

        Small {
            x: rootPlatenShelf.paged ? 0 : 32
            y: parent.height - (rootPlatenShelf.paged ? 26 : 38)
            width: rootPlatenShelf.paged ? parent.width : list.width
            horizontalAlignment: rootPlatenShelf.paged ? Text.AlignHCenter : Text.AlignLeft
            opacity: rootPlatenShelf.shownAt(3)
            color: rootPlatenShelf.message ? rootPlatenShelf.isError ? rootPlatenShelf.pt.messageErrorColor : rootPlatenShelf.pt.helpKeyColor : rootPlatenShelf.pt.helpTextColor
            text: rootPlatenShelf.message ? rootPlatenShelf.message : (rootPlatenShelf.hits.length > 0 ? "Enter opens the line  ·  Ctrl+↑ ↓: lines" : "Enter opens") + "  ·  Tab: which books  ·  Shift+Tab: order (" + (rootPlatenShelf.groups[rootPlatenShelf.groupAt].name === "series" ? "as in the series" : rootPlatenShelf.orders[rootPlatenShelf.orderAt].name) + ")  ·  Ctrl+G: groups (" + rootPlatenShelf.groups[rootPlatenShelf.groupAt].name + ")" + (rootPlatenShelf.groupAt > 0 ? "  ·  Ctrl+S: stacks (" + (rootPlatenShelf.pt.shelfStacks ? "on" : "off") + ")" : "") + (rootPlatenShelf.isInStack ? "  ·  Esc: back to the stacks" : "  ·  Esc") + (rootPlatenShelf.paged ? "  ·  " + rootPlatenShelf.modeHint : "") + (rootPlatenShelf.library.fetching ? "  ·  looking for missing covers…" : "")
        }

        Item {
            id: side

            x: parent.width - width - (rootPlatenShelf.paged ? 30 : 32)
            y: rootPlatenShelf.cardsY + 32 + rootPlatenShelf.riseAt(2)
            width: 320
            height: rootPlatenShelf.cardsHeight - 64
            opacity: rootPlatenShelf.shownAt(2)
            visible: rootPlatenShelf.current !== null

            readonly property var book: rootPlatenShelf.current || ({ page: "", title: "", author: "", series: "", volume: "", year: "", status: "", medium: "", rating: 0, finished: "", history: [], takeaway: "", about: "", cover: "", stub: false })

            Rectangle {
                x: -28
                visible: !rootPlatenShelf.paged
                width: 1
                height: parent.height
                color: rootPlatenShelf.pt.helpLineColor
            }
            Cover {
                id: big

                width: 240
                height: Math.min(360, side.height * 0.42)
                book: side.book.stack ? side.book.books[0] : side.book
            }
            Column {
                id: facts

                y: big.height + 22
                width: parent.width
                height: finishing.y - y - 16
                clip: true
                spacing: 9

                PlatenFormat {
                    pt: rootPlatenShelf.pt
                    medium: side.book.medium
                    size: 22
                }
                Caps {
                    width: parent.width
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    lineHeight: 0.92
                    font.pixelSize: 34
                    text: side.book.title.toUpperCase()
                }
                Small {
                    width: parent.width
                    font.pixelSize: 18
                    text: side.book.author
                }
                Small {
                    width: parent.width
                    visible: text.length > 0
                    text: [side.book.series + (side.book.series && side.book.volume ? " " + side.book.volume : ""), side.book.year].filter(part => part).join("  ·  ")
                }
                Text {
                    visible: text.length > 0
                    text: rootPlatenShelf.stars(side.book.rating)
                    color: rootPlatenShelf.pt.lampColor
                    font.pixelSize: 20
                }
                Small {
                    width: parent.width
                    text: [side.book.status, side.book.status === "finished" ? side.book.finished : ""].filter(part => part).join("  ·  ")
                }
                Small {
                    width: parent.width
                    visible: text.length > 0
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    text: rootPlatenShelf.timesBefore(side.book)
                }
                Text {
                    width: parent.width
                    visible: text.length > 0 && rootPlatenShelf.hits.length === 0
                    topPadding: 8
                    wrapMode: Text.Wrap
                    textFormat: Text.PlainText
                    maximumLineCount: side.book.stack ? 20 : rootPlatenShelf.isPicking ? 3 : 7
                    elide: Text.ElideRight
                    color: rootPlatenShelf.pt.helpKeyColor
                    font.family: rootPlatenShelf.pt.fontFamily
                    font.pixelSize: 17
                    lineHeight: 1.35
                    text: side.book.takeaway
                }
                Small {
                    width: parent.width
                    visible: side.book.stub && side.book.status === "finished" && rootPlatenShelf.hits.length === 0
                    text: "No words of your own yet. Ctrl+T asks you for them."
                }
                Small {
                    width: parent.width
                    visible: text.length > 0 && rootPlatenShelf.hits.length === 0
                    topPadding: 6
                    wrapMode: Text.Wrap
                    maximumLineCount: rootPlatenShelf.isPicking ? 3 : 9
                    lineHeight: 1.15
                    text: side.book.about || ""
                }
            }

            // What you typed, found in the notes of this book.
            ListView {
                id: found

                y: facts.y + facts.implicitHeight + 16
                width: parent.width
                height: Math.max(0, finishing.y - y - 16)
                clip: true
                spacing: 6
                visible: !rootPlatenShelf.isPicking
                boundsBehavior: Flickable.StopAtBounds
                model: rootPlatenShelf.hits
                currentIndex: rootPlatenShelf.hitAt
                highlightMoveDuration: 90
                onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

                delegate: Rectangle {
                    id: hit

                    required property var modelData
                    required property int index

                    width: found.width
                    height: words.y + words.height + 8
                    radius: 8
                    color: index === rootPlatenShelf.hitAt ? rootPlatenShelf.pt.selectionColor : "transparent"

                    Small {
                        x: 10
                        y: 6
                        width: parent.width - 20
                        font.pixelSize: 13
                        text: hit.modelData.heading
                    }
                    Text {
                        id: words

                        x: 10
                        y: hit.modelData.heading ? 25 : 8
                        width: parent.width - 20
                        wrapMode: Text.Wrap
                        maximumLineCount: 6
                        elide: Text.ElideRight
                        textFormat: Text.StyledText
                        color: rootPlatenShelf.pt.helpKeyColor
                        font.pixelSize: 15
                        text: Words.marked(hit.modelData.text, rootPlatenShelf.typed, rootPlatenShelf.pt.lampColor)
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (hit.index === rootPlatenShelf.hitAt)
                                rootPlatenShelf.take();
                            else
                                rootPlatenShelf.hitAt = hit.index;
                        }
                    }
                }
            }

            // Finishing the book, always at the bottom of the panel.
            Column {
                id: finishing

                y: side.height - height
                width: parent.width
                spacing: 10

                Caps {
                    visible: rootPlatenShelf.isPicking
                    font.pixelSize: 20
                    text: "FINISHED ON"
                }
                PlatenDayPicker {
                    id: picker

                    width: parent.width
                    height: implicitHeight
                    visible: rootPlatenShelf.isPicking
                    pt: rootPlatenShelf.pt

                    onPicked: rootPlatenShelf.mark(iso)
                }
                Small {
                    width: parent.width
                    visible: !side.book.stack
                    wrapMode: Text.Wrap
                    elide: Text.ElideNone
                    text: !rootPlatenShelf.isPicking ? (side.book.status === "finished" ? "Ctrl+R: start again  ·  Ctrl+F: the date" : "Ctrl+F: finished it") + (side.book.status === "to-read" ? "" : "  ·  Ctrl+T: interview")
                        : (side.book.status === "finished" ? "Enter: once more  ·  Ctrl+Enter: correct the last date  ·  Backspace: remove it" : "Enter saves  ·  arrows, PgUp PgDn") + "  ·  Home: today  ·  Esc"
                }
            }
        }
    }

    // Enter on a book: KIP's list for a Markdown file, with Platen in front.
    KipOpenWith {
        id: openWith

        // The page and the line that were chosen; the list of books may change meanwhile.
        property string page: ""
        property string line: ""

        anchors.fill: parent
        kipTheme: rootPlatenShelf.pt.qreep.modules.kip
        iconFontFamily: rootPlatenShelf.pt.qreep.iconFontFamily
        first: [{ id: "platen", label: "Platen", hint: line ? "on the paper, at the line" : "on the paper", icon: "󰼭" }]
        onPicked: option => {
            rootPlatenShelf.putAway();
            if (option.id === "platen")
                rootPlatenShelf.chosen(page, line);
            else
                rootPlatenShelf.openRequested(option, path);
        }
    }
}
