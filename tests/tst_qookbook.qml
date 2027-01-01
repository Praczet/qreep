import QtQuick
import QtTest
import "../components"
import "../modules/qookbook"
import "../modules/qookbook/QookbookAmounts.js" as Amounts
import "../modules/qookbook/QookbookMeals.js" as Meals
import "../modules/qookbook/QookbookShopping.js" as Shopping

// Qookbook's page, with made-up recipes and without the shell.
TestCase {
    id: testCase

    name: "Qookbook"
    width: 1600
    height: 1000
    visible: true
    when: windowShown

    QtObject {
        id: desktop

        readonly property color on_surface: "white"
        readonly property color surface: "#222222"
        readonly property color background: "#111111"
        readonly property color primary: "orange"
        readonly property color on_primary: "black"
        readonly property color successColor: "green"
        readonly property color error: "red"
        readonly property string iconFontFamily: "monospace"
        // Cooking weeks start on Saturday, and the one from 2 January 2027 is ours.
        readonly property QtObject config: QtObject {
            property var kept: ({})

            function set(key, value) {
                kept = Object.assign({}, kept, { [key]: value });
            }
            function get(key, fallback) {
                if (kept[key] !== undefined)
                    return kept[key];
                return key === "qookbook.myWeek" ? "2027-01-02" : fallback;
            }

            function choice(key, fallback, options) {
                return key === "qookbook.weekStart" && options.includes("saturday") ? "saturday" : fallback;
            }
        }
        readonly property QtObject modules: QtObject {
            readonly property QtObject qyuiLook: QtObject {}
            readonly property QtObject platen: QtObject {
                readonly property string calendarCapsFamily: "sans"
                readonly property string fontFamily: "monospace"
                readonly property color helpKeyColor: "white"
                readonly property color helpTextColor: "grey"
                readonly property color printSpotColor: "red"
                readonly property int cardGap: 40
            }
            readonly property QtObject kip: QtObject {
                readonly property string logseqGraphDir: "/notes"
                readonly property var markdownOpeners: [{ id: "bymyheart", label: "By my heart", hint: "", icon: "" }]
                readonly property bool reducedMotion: true
                readonly property int chooserOverlayMaxWidth: 520
                readonly property int chooserPreviewWidth: 180
                readonly property int chooserRadius: 22
                readonly property int rowRadius: 7
                readonly property int commandRowHeight: 38
                readonly property int bodyPixelSize: 13
                readonly property int metaPixelSize: 10
                readonly property int iconPixelSize: 18
                readonly property int appMoveDuration: 0
                readonly property int appFadeDuration: 0
                readonly property real appGlideSpring: 4
                readonly property real appGlideDamping: 0.3
                readonly property real listSelectedShift: 4
                readonly property color primaryTextColor: "white"
                readonly property color secondaryTextColor: "grey"
                readonly property color rowSelectedColor: "blue"
                readonly property color rowSelectedBorderColor: "blue"
                readonly property color accentColor: "blue"
            }
        }
    }

    QookbookTheme {
        id: theme

        qreep: desktop
    }

    QreepEntrance {
        id: arrived

        presence: 1
        slots: 4
    }

    QtObject {
        id: kitchen

        property var recipes: []
        property var meals: []
        property var asked: []
        property string error: ""
        property string complaint: ""
        property bool loading: false
        property bool adding: false
        property var shopping: ({ home: ["salt"], lists: {}, path: "" })
        property var printers: ["Office", "Home"]
        property string code: ""
        property string encoded: ""
        property string said: ""
        property string copied: ""
        property string ai: "claude"
        property var wanted: []
        readonly property QookbookInterview interview: QookbookInterview {
            onWanted: (what, talk) => kitchen.wanted = kitchen.wanted.concat([[what, talk.id].concat(talk.turns.map(turn => turn.answer))])
        }

        function copy(text) {
            copied = text;
        }
        function findPrinters() {
        }
        function encode(text) {
            encoded = text;
        }
        function change(words) {
            asked = asked.concat([words.join(" ")]);
        }
    }

    Component {
        id: body

        QookbookBody {
            anchors.fill: parent
            st: theme
            service: kitchen
            entrance: arrived
        }
    }

    SignalSpy {
        id: spy
    }

    function recipe(title, more) {
        return Object.assign({
            page: title, path: "/notes/pages/" + title + ".md", draft: false, title: title, alias: "", meals: [], minutes: 0, time: "", serves: "", makes: "", lines: [], cover: "",
            ingredients: [], steps: [], tips: [], mine: [], look: [], diagram: null, words: title
        }, more);
    }

    function node(key, col) {
        return { key: key, text: key, shape: "step", time: "", colour: "", bare: false, strong: false, lane: -1, line: col, along: col, col: col, row: 0, span: 1 };
    }

    function meal(title, day, which, more) {
        return Object.assign({ key: title + " " + day, done: false, cook: true, title: title, page: title, day: day, meal: which, amount: "", stars: 0, note: "" }, more);
    }

    function init() {
        kitchen.meals = [];
        kitchen.asked = [];
        kitchen.complaint = "";
        kitchen.said = "";
        kitchen.copied = "";
        if (kitchen.interview.talk)
            kitchen.interview.leave();
        kitchen.wanted = [];
        kitchen.shopping = { home: ["salt"], lists: {}, path: "/notes/pages/Shopping.md" };
        desktop.config.kept = {};
        kitchen.recipes = [
            recipe("Goulash", { meals: ["lunch", "dinner"], minutes: 180, time: "3 h", words: "Goulash Gulasz wołowy beef red pepper onion", ingredients: [{ count: 1, to: null, unit: "kg", said: "1 kg", name: "beef", note: "" }],
                steps: [{ title: "Cut", text: "it." }, { title: "Boil", text: "it <long>." }],
                diagram: { title: "", code: "", problems: [], lanes: [], nodes: [node("a", 0), node("b", 1)], edges: [{ from: 0, to: 1, say: "", while: false }], steps: [1, -1] } }),
            recipe("Pancakes", { meals: ["breakfast"], minutes: 20, time: "20 min", serves: "4", words: "Pancakes flour milk eggs onion" }),
            recipe("Tea", { draft: true, path: "" })
        ];
    }

    function page(): var {
        const made = createTemporaryObject(body, testCase);

        made.open("");
        // A Friday, the last day of somebody else's week.
        made.arrive(new Date(2027, 0, 1));
        return made;
    }

    function titles(page) {
        return page.results.map(recipe => recipe.title).join(" ");
    }

    function test_amounts_data() {
        const of = (count, unit, to) => ({ count: count, to: to || null, unit: unit, said: "as it was" });

        return [
            { tag: "the page", entry: of(1, "kg"), factor: 1, want: "as it was" },
            { tag: "words", entry: { count: null, to: null, unit: "", said: "a pinch" }, factor: 2, want: "a pinch" },
            { tag: "half a kilo", entry: of(1, "kg"), factor: 0.5, want: "500 g" },
            { tag: "a kilo and a half", entry: of(750, "g"), factor: 2, want: "1.5 kg" },
            { tag: "nobody weighs 333 g", entry: of(500, "g"), factor: 2 / 3, want: "335 g" },
            { tag: "litres", entry: of(200, "ml"), factor: 1.25, want: "250 ml" },
            { tag: "fractions", entry: of(1, "tsp"), factor: 1.5, want: "1½ tsp" },
            { tag: "thirds", entry: of(1 / 3, "tsp"), factor: 2, want: "⅔ tsp" },
            { tag: "nearly one", entry: of(1, "tsp"), factor: 0.97, want: "1 tsp" },
            { tag: "one clove", entry: of(4, "cloves"), factor: 0.25, want: "1 clove" },
            { tag: "two bunches", entry: of(1, "bunch"), factor: 2, want: "2 bunches" },
            { tag: "no unit", entry: of(3, ""), factor: 2, want: "6" },
            { tag: "from and to", entry: of(2, "", 3), factor: 2, want: "4–6" },
            { tag: "over a kilo", entry: of(400, "g", 600), factor: 2, want: "800 g–1.2 kg" }
        ];
    }

    function test_amounts(data) {
        compare(Amounts.said(data.entry, data.factor), data.want);
    }

    function test_a_note_with_a_number_is_about_the_page() {
        compare(Amounts.note({ note: "about 270 g" }, 1), "about 270 g");
        compare(Amounts.note({ note: "about 270 g" }, 2), "");
        compare(Amounts.note({ note: "chopped" }, 2), "chopped");
    }

    function test_people() {
        const four = { serves: "4-6" };

        compare(Amounts.label(four, 1), "for 4-6");
        compare(Amounts.label(four, Amounts.step(four, 1, 1)), "for 5");
        compare(Amounts.step(four, 0.25, -1), 0.25);
        compare(Amounts.label({ serves: "" }, Amounts.step({ serves: "" }, 1, 1)), "1½×");
        compare(Amounts.step({ serves: "" }, 0.5, -1), 0.5);
    }

    function test_search_and_meals() {
        const shelf = page();

        compare(titles(shelf), "Goulash Pancakes Tea");
        keyClick("o");
        keyClick("n");
        compare(titles(shelf), "Goulash Pancakes");
        shelf.open("onion red");
        compare(titles(shelf), "Goulash");
        shelf.open("wolowy");
        compare(titles(shelf), "Goulash");
        shelf.open("");
        keyClick(Qt.Key_Tab);
        compare(titles(shelf), "Pancakes");
        for (let at = 0; at < 3; at++)
            keyClick(Qt.Key_Tab);
        compare(shelf.filters[shelf.filterAt].name, "up to 30 min");
        compare(titles(shelf), "Pancakes");
        keyClick(Qt.Key_Tab);
        compare(titles(shelf), "Goulash Pancakes");
        kitchen.meals = [meal("Goulash", "2026-12-12", "dinner", { done: true })];
        compare(titles(shelf), "Pancakes");
        keyClick(Qt.Key_Tab);
        keyClick(Qt.Key_Backtab);
        compare(titles(shelf), "Pancakes Goulash Tea");
    }

    function test_more_people_until_another_recipe() {
        const shelf = page();

        keyClick(Qt.Key_Right);
        compare(shelf.current.title, "Pancakes");
        keyClick("+");
        keyClick("+");
        compare(shelf.factor, 1.5);
        keyClick("-");
        compare(shelf.factor, 1.25);
        keyClick(Qt.Key_Left);
        compare(shelf.factor, 1);
        shelf.open("onion", "Pancakes");
        compare(shelf.current.title, "Pancakes");
        shelf.open("");
        // The list comes again from the disk, and you stay where you are.
        keyClick(Qt.Key_Right);
        keyClick("+");
        kitchen.recipes = [recipe("Apple pie", {})].concat(kitchen.recipes);
        compare(shelf.current.title, "Pancakes");
        compare(shelf.factor, 1.25);
    }

    function test_large_and_the_step_of_a_box() {
        const shelf = page();

        keyClick(Qt.Key_Return);
        verify(shelf.large);
        tryCompare(shelf, "grown", 1);
        const sheet = findChild(shelf, "sheet");

        verify(sheet);
        compare(sheet.step, null);
        keyClick(Qt.Key_Right);
        compare(sheet.step.title, "Boil");
        keyClick(Qt.Key_Right);
        compare(sheet.current, 1);
        compare(sheet.step, null);
        // Letters are keys here, not words to look for.
        keyClick("f");
        compare(sheet.current, -1);
        compare(shelf.typed.length, 0);
        spy.target = shelf;
        spy.signalName = "closeRequested";
        spy.clear();
        keyClick(Qt.Key_Escape);
        verify(!shelf.large);
        compare(spy.count, 0);
        keyClick(Qt.Key_Escape);
        compare(spy.count, 1);
    }

    function test_a_link_becomes_a_draft() {
        const shelf = page();

        spy.target = shelf;
        spy.signalName = "addRequested";
        spy.clear();
        shelf.open("https://x.y/beef");
        // The link's own dash is not "fewer people".
        keyClick("-");
        keyClick("1");
        keyClick(Qt.Key_Return);
        compare(spy.count, 1);
        compare(spy.signalArguments[0][0], "https://x.y/beef-1");
        verify(!shelf.large);
    }

    function test_what_is_pasted_data() {
        return [
            { tag: "a phone shares", text: "Look at this! https://x.y/a", source: true, isText: false },
            { tag: "a file", text: "file:///home/me/soup.pdf", source: true, isText: false },
            { tag: "the recipe", text: "Onion soup\n2 onions\nBoil them.", source: true, isText: true },
            { tag: "one long line", text: "onion ".repeat(20), source: true, isText: true },
            { tag: "only words", text: "onion red", source: false, isText: false }
        ];
    }

    function test_what_is_pasted(data) {
        const shelf = page();

        spy.target = shelf;
        spy.signalName = "addRequested";
        spy.clear();
        shelf.open(data.text);
        compare(shelf.isSource, data.source);
        compare(shelf.isText, data.isText);
        compare(shelf.results.length, data.source ? 0 : 1);
        keyClick(Qt.Key_Return);
        compare(spy.count, data.source ? 1 : 0);
        if (data.source)
            compare(spy.signalArguments[0][0], data.text.trim());
    }

    function test_open_with() {
        const shelf = page();

        spy.target = shelf;
        spy.signalName = "openRequested";
        spy.clear();
        keyClick("o", Qt.ControlModifier);
        keyClick(Qt.Key_Return);
        compare(spy.count, 1);
        compare(spy.signalArguments[0][0].title, "Goulash");
        compare(spy.signalArguments[0][1].id, "platen");
        // A draft has no file yet, so there is nothing to choose.
        shelf.open("tea");
        keyClick("o", Qt.ControlModifier);
        compare(spy.count, 2);
        compare(spy.signalArguments[1][1].id, "platen");
    }

    function test_weeks() {
        const day = Meals.number("2027-01-01");
        const week = (today, mine, first) => Meals.iso(Meals.opening(Meals.number(today), mine, first));

        compare(Meals.iso(Meals.weekOf(day, 1)), "2026-12-28");
        compare(Meals.iso(Meals.weekOf(day, 6)), "2026-12-26");
        compare(Meals.iso(Meals.weekOf(Meals.number("2027-01-02"), 6)), "2027-01-02");
        // Today is not ours, tomorrow starts ours, and it is ours until its last day.
        compare(week("2027-01-01", "2027-01-02", 6), "2027-01-02");
        compare(week("2027-01-08", "2027-01-02", 6), "2027-01-02");
        compare(week("2027-01-09", "2027-01-02", 6), "2027-01-16");
        // Any day of one of them will do, also a later one; and over the summer time.
        compare(week("2027-01-01", "2027-01-20", 6), "2027-01-02");
        compare(week("2027-06-30", "2027-01-02", 6), "2027-07-03");
        compare(week("2027-01-01", "", 6), "2026-12-26");
        compare(Meals.ofDate(new Date(2027, 0, 1, 23, 59)), day);
        verify(isNaN(Meals.number("soon")));
    }

    function test_days_in_words() {
        const today = Meals.number("2027-01-01");
        const at = Meals.number;

        compare(Meals.span(at("2027-01-02"), today), "2 to 8 January");
        compare(Meals.span(at("2027-01-30"), today), "30 January to 5 February");
        compare(Meals.span(at("2026-12-26"), today), "26 December 2026 to 1 January");
        compare(Meals.away(at("2026-12-26"), today, 6), "this week");
        compare(Meals.away(at("2027-01-02"), today, 6), "next week");
        compare(Meals.away(at("2027-01-16"), today, 6), "in 3 weeks");
        compare(Meals.spoken(at("2027-01-04"), today), "Monday 4 January");
        compare(Meals.spoken(at("2027-01-02"), today), "tomorrow");
        compare(Meals.short(at("2027-01-02")), "Sat 2");
    }

    function test_what_a_recipe_remembers() {
        const today = Meals.number("2027-01-01");
        const of = meals => Meals.history(meals, "Goulash", today);
        const one = meal("Goulash", "2026-12-12", "dinner", { done: true, stars: 4, note: "less salt" });

        compare(Meals.past(of([]), today), "");
        compare(Meals.past(of([one]), today), "cooked once, on 12 December 2026");
        // Eating what is left is not cooking, and it says nothing about how it was.
        const story = of([one, meal("Goulash", "2026-12-13", "lunch", { done: true, cook: false }), meal("Goulash", "2026-12-31", "dinner", { done: true }),
            meal("Tea", "2027-01-01", "lunch"), meal("Goulash", "2026-12-30", "dinner"), meal("Goulash", "2027-01-04", "dinner")]);

        compare(Meals.past(story, today), "cooked twice, last yesterday");
        compare(story.stars, 4);
        compare(story.note, "less salt");
        compare(story.next.day, "2027-01-04");
    }

    function test_a_plan_says_how_much() {
        compare(Amounts.factor({ serves: "4" }, "for 6"), 1.5);
        compare(Amounts.factor({ serves: "" }, "for 6"), 1);
        compare(Amounts.factor({ serves: "" }, "1½×"), 1.5);
        compare(Amounts.factor({ serves: "" }, "½×"), 0.5);
        compare(Amounts.factor({ serves: "" }, "2×"), 2);
        compare(Amounts.factor({ serves: "" }, ""), 1);
    }

    function test_plan_a_recipe() {
        const shelf = page();

        kitchen.meals = [meal("Tea", "2027-01-02", "dinner")];
        keyClick("+");
        keyClick("d", Qt.ControlModifier);
        // Good for lunch and dinner, and Saturday's dinner is taken.
        compare(Meals.iso(shelf.week + shelf.dayAt) + Meals.MEALS[shelf.mealAt], "2027-01-03dinner");
        keyClick(Qt.Key_Right);
        keyClick(Qt.Key_Return);
        compare(kitchen.asked[0], "plan --day 2027-01-04 --meal dinner --amount 1½× -- Goulash");
        verify(!shelf.walking);
        // The next one, for what is left: no letter reaches the search.
        keyClick("d", Qt.ControlModifier);
        keyClick(Qt.Key_Up);
        keyClick("x");
        keyClick("l");
        compare(kitchen.asked[1], "plan --day 2027-01-03 --meal lunch --left -- Goulash");
        compare(shelf.query, "");
        keyClick("x");
        compare(shelf.query, "x");
    }

    function test_weeks_turn() {
        const shelf = page();
        const first = shelf.week;

        keyClick(Qt.Key_Right, Qt.ControlModifier);
        compare(shelf.week, first + 7);
        keyClick(Qt.Key_Left, Qt.ControlModifier);
        keyClick("w", Qt.ControlModifier);
        shelf.dayAt = 0;
        keyClick(Qt.Key_Left);
        compare([shelf.week, shelf.dayAt], [first - 7, 6]);
        keyClick(Qt.Key_Right);
        compare([shelf.week, shelf.dayAt], [first, 0]);
        spy.target = shelf;
        spy.signalName = "closeRequested";
        spy.clear();
        keyClick(Qt.Key_Escape);
        verify(!shelf.walking);
        compare(spy.count, 0);
    }

    function test_walk_through_the_meals() {
        const shelf = page();

        kitchen.meals = [meal("Pancakes", "2027-01-02", "breakfast", { amount: "for 6" })];
        compare(shelf.current.title, "Goulash");
        keyClick("w", Qt.ControlModifier);
        shelf.dayAt = 0;
        keyClick(Qt.Key_Space);
        compare(kitchen.asked.length, 0);
        keyClick(Qt.Key_Up);
        keyClick(Qt.Key_Up);
        // The card shows what stands there, for as many as it is planned for.
        compare(shelf.current.title, "Pancakes");
        compare(shelf.factor, 1.5);
        keyClick(Qt.Key_Space);
        keyClick(Qt.Key_Escape);
        keyClick("4");
        keyClick(Qt.Key_Escape);
        keyClick(Qt.Key_Delete);
        compare(kitchen.asked, ["cooked -- Pancakes 2027-01-02", "rate --stars 4 -- Pancakes 2027-01-02", "unplan -- Pancakes 2027-01-02"]);
        keyClick(Qt.Key_Return);
        verify(shelf.large);
        keyClick(Qt.Key_Escape);
        verify(shelf.walking);
        keyClick(Qt.Key_Escape);
        compare(shelf.current.title, "Goulash");
        compare(shelf.factor, 1);
    }

    function test_two_dishes_for_one_meal() {
        const shelf = page();

        kitchen.meals = [meal("Goulash", "2027-01-02", "dinner"), meal("Pancakes", "2027-01-02", "dinner")];
        keyClick("w", Qt.ControlModifier);
        shelf.dayAt = 0;
        compare(shelf.current.title, "Goulash");
        keyClick(Qt.Key_Tab);
        compare(shelf.current.title, "Pancakes");
        verify(findChild(shelf, "told").text.includes("2 of 2"));
        keyClick(Qt.Key_Delete);
        compare(kitchen.asked, ["unplan -- Pancakes 2027-01-02"]);
        kitchen.meals = [kitchen.meals[0]];
        compare(shelf.current.title, "Goulash");
        kitchen.meals = [kitchen.meals[0], meal("Pancakes", "2027-01-02", "dinner")];
        keyClick(Qt.Key_Tab);
        keyClick(Qt.Key_Right);
        keyClick(Qt.Key_Left);
        compare(shelf.current.title, "Goulash");
        // One more, on a day that is taken.
        keyClick(Qt.Key_Escape);
        kitchen.meals = [kitchen.meals[0]];
        keyClick("d", Qt.ControlModifier);
        shelf.dayAt = 0;
        shelf.mealAt = 2;
        verify(findChild(shelf, "told").text.endsWith("Goulash is there already"));
        keyClick(Qt.Key_Escape);
        shelf.select(1);
        keyClick("d", Qt.ControlModifier);
        shelf.dayAt = 0;
        shelf.mealAt = 2;
        verify(findChild(shelf, "told").text.endsWith("Goulash + Pancakes"));
        keyClick(Qt.Key_Return);
        compare(kitchen.asked[1], "plan --day 2027-01-02 --meal dinner -- Pancakes");
    }

    // The other way round: the place first, and then what to put there.
    function test_a_dish_from_the_place() {
        const shelf = page();
        const week = findChild(shelf, "week");

        kitchen.meals = [meal("Goulash", "2027-01-02", "dinner")];
        compare(week.guide, null);
        keyClick("w", Qt.ControlModifier);
        shelf.dayAt = 0;
        shelf.mealAt = 2;
        compare(week.guide, { day: 0, meal: 2 });
        keyClick("a");
        verify(shelf.choosing);
        // The lines stay, and the shelf has the keys.
        compare(week.guide, { day: 0, meal: 2 });
        for (const letter of "panc")
            keyClick(letter);
        compare(shelf.onShelf.title, "Pancakes");
        verify(findChild(shelf, "told").text.endsWith("Goulash + Pancakes"));
        keyClick(Qt.Key_Return);
        compare(kitchen.asked, ["plan --day 2027-01-02 --meal dinner -- Pancakes"]);
        verify(shelf.walking && !shelf.choosing);
        // An empty place asks with Enter, and Esc goes back to it.
        keyClick(Qt.Key_Right);
        keyClick(Qt.Key_Return);
        verify(shelf.choosing);
        keyClick(Qt.Key_Escape);
        verify(shelf.walking && !shelf.choosing);
        compare(shelf.dayAt, 1);
        // What is left of it is eaten, not cooked.
        keyClick(Qt.Key_Return);
        keyClick(Qt.Key_Return, Qt.ShiftModifier);
        compare(kitchen.asked[1], "plan --day 2027-01-03 --meal dinner --left -- Pancakes");
        // A draft cannot stand there, and you are still asked.
        keyClick("a");
        shelf.select(shelf.results.findIndex(recipe => recipe.draft));
        keyClick(Qt.Key_Return);
        compare(kitchen.asked.length, 2);
        verify(kitchen.complaint.includes("Ctrl+S"));
        verify(shelf.choosing);
    }

    function test_move_a_meal() {
        const shelf = page();

        kitchen.meals = [meal("Goulash", "2027-01-02", "dinner")];
        keyClick("w", Qt.ControlModifier);
        shelf.dayAt = 0;
        keyClick("m");
        keyClick(Qt.Key_Right);
        keyClick(Qt.Key_Up);
        keyClick(Qt.Key_Return);
        compare(kitchen.asked, ["move --day 2027-01-03 --meal lunch -- Goulash 2027-01-02"]);
        verify(shelf.walking);
        compare(shelf.moving, null);
        // Put down where it was, or Esc: nothing is asked.
        shelf.mealAt = 2;
        shelf.dayAt = 0;
        keyClick("m");
        keyClick(Qt.Key_Return);
        keyClick("m");
        keyClick(Qt.Key_Right);
        keyClick(Qt.Key_Escape);
        compare(kitchen.asked.length, 1);
        verify(shelf.walking);
    }

    function test_keys_that_lead_there() {
        const shelf = page();
        const week = findChild(shelf, "week");

        keyPress(Qt.Key_Alt);
        verify(week.showKeys);
        keyClick("3", Qt.AltModifier);
        keyClick("b", Qt.AltModifier);
        compare(week.guide, { day: 2, meal: 0 });
        keyRelease(Qt.Key_Alt);
        verify(!week.showKeys);
        keyPress(Qt.Key_Control);
        compare(shelf.held, Qt.Key_Control);
        verify(shelf.showsKeys && !week.showKeys);
        keyClick("2", Qt.ControlModifier);
        keyRelease(Qt.Key_Control);
        compare(shelf.held, 0);
        verify(!shelf.walking);
        compare(shelf.current.title, "Pancakes");
        keyClick("9", Qt.ControlModifier);
        compare(shelf.current.title, "Pancakes");
        keyClick("r", Qt.ControlModifier);
        verify(shelf.large);
        keyClick("r", Qt.ControlModifier);
        verify(!shelf.large);
        // From the week to the search, and what you type is a search again.
        keyClick("w", Qt.ControlModifier);
        keyClick("f", Qt.ControlModifier);
        keyClick("g");
        compare(shelf.current.title, "Goulash");
        // The release goes to the palette, and nothing may stay on show.
        keyPress(Qt.Key_Control);
        keyClick("/", Qt.ControlModifier);
        keyRelease(Qt.Key_Control);
        keyClick(Qt.Key_Escape);
        compare(shelf.held, 0);
    }

    function test_drag() {
        const shelf = page();
        const week = findChild(shelf, "week");
        const books = findChild(shelf, "shelf");
        const at = (day, which) => ({ x: week.labelWidth + (day + 0.5) * week.dayWidth, y: week.rowsY + (which + 0.5) * week.rowHeight });
        const drag = (from, x, y, to) => {
            const end = from.mapFromItem(week, to.x, to.y);

            mousePress(from, x, y);
            mouseMove(from, x + 12, y + 4);
            mouseMove(from, end.x, end.y);
        };

        kitchen.meals = [meal("Goulash", "2027-01-02", "dinner")];
        // From the shelf onto a day.
        drag(books, 60, 60, at(3, 1));
        compare(shelf.dragged.title, "Goulash");
        compare([week.guide.day, week.guide.meal], [3, 1]);
        mouseRelease(books, 0, 0);
        compare(kitchen.asked, ["plan --day 2027-01-05 --meal lunch -- Goulash"]);
        compare(shelf.dragged, null);
        // Beside the days nothing happens, and neither does it after Esc.
        drag(books, 60, 60, { x: 5, y: 5 });
        compare(week.guide, null);
        mouseRelease(books, 0, 0);
        drag(books, 60, 60, at(3, 1));
        keyClick(Qt.Key_Escape);
        mouseRelease(books, 0, 0);
        compare(kitchen.asked.length, 1);
        // The system broke it off.
        drag(books, 60, 60, at(3, 1));
        books.canceled();
        mouseRelease(books, 0, 0);
        compare(shelf.dragged, null);
        compare(kitchen.asked.length, 1);
        // Inside the week, also to another one on the way.
        const from = at(0, 2);

        drag(week, from.x, from.y, at(4, 0));
        mouseRelease(week, at(4, 0).x, at(4, 0).y);
        compare(kitchen.asked[1], "move --day 2027-01-06 --meal breakfast -- Goulash 2027-01-02");
        drag(week, from.x, from.y, at(4, 0));
        keyClick(Qt.Key_Right, Qt.ControlModifier);
        mouseRelease(week, at(4, 0).x, at(4, 0).y);
        compare(kitchen.asked[2], "move --day 2027-01-13 --meal breakfast -- Goulash 2027-01-02");
        keyClick(Qt.Key_Left, Qt.ControlModifier);
        // Back onto itself: nothing. An empty place has nothing to take.
        drag(week, from.x, from.y, from);
        mouseRelease(week, from.x, from.y);
        drag(week, at(1, 1).x, at(1, 1).y, at(4, 0));
        compare(shelf.dragged, null);
        mouseRelease(week, at(4, 0).x, at(4, 0).y);
        compare(kitchen.asked.length, 3);
        // A click is still a click: here, and again for something to put there.
        mouseClick(week, at(1, 1).x, at(1, 1).y);
        compare(week.guide, { day: 1, meal: 1 });
        verify(shelf.walking);
        mouseClick(week, at(1, 1).x, at(1, 1).y);
        verify(shelf.choosing);
    }

    // As recipe_shelf.py reads "2 big onions, about 400 g".
    function some(count, unit, name, note) {
        return { count: count, to: null, unit: unit, said: count === null ? unit : (count + " " + unit).trim(), name: name, note: note || "" };
    }

    function test_shopping_data() {
        return [
            { tag: "the same twice", all: [some(1, "big", "onion"), some(1, "big", "onion")], said: "2 big", name: "onions" },
            { tag: "two sizes", all: [some(1, "big", "onion"), some(2, "small", "onions")], said: "3", name: "onion" },
            { tag: "half a one", all: [some(0.5, "", "lemon")], said: "1", name: "lemon" },
            { tag: "two halves", all: [some(0.5, "", "lemon"), some(0.5, "", "lemon")], said: "1", name: "lemon" },
            { tag: "pieces and weight", all: [some(1, "big", "onion", "about 200 g"), some(1, "", "onions"), some(350, "g", "onion")], said: "750 g", name: "onions" },
            { tag: "nobody knows what one weighs", all: [some(2, "", "onions"), some(350, "g", "onion")], said: "2 + 350 g", name: "onions" },
            { tag: "weights", all: [some(900, "g", "beef"), some(0.5, "kg", "beef")], said: "1.4 kg", name: "beef" },
            { tag: "spoons", all: [some(2, "tsp", "honey"), some(1, "heaped tbsp", "honey")], said: "1⅔ tbsp", name: "honey" },
            { tag: "spoons and a bottle", all: [some(2, "tbsp", "cream"), some(200, "ml", "cream")], said: "230 ml", name: "cream" },
            { tag: "flour in spoons", all: [some(2, "level tbsp", "flour"), some(250, "g", "plain flour")], said: "265 g", name: "flour" },
            { tag: "a pinch more", all: [some(null, "a pinch", "sugar"), some(1, "pinch", "sugar"), some(100, "g", "sugar")], said: "100 g", name: "sugar" },
            { tag: "only a pinch", all: [some(null, "a pinch", "sugar")], said: "a pinch", name: "sugar" },
            { tag: "nobody knows how much", all: [some(null, "?", "cream")], said: "?", name: "cream" },
            { tag: "as the page says it", all: [some(227, "g", "butter")], said: "227 g", name: "butter" },
            { tag: "garlic both ways", all: [some(3, "", "garlic cloves"), some(2, "cloves", "garlic")], said: "5 cloves", name: "garlic" }
        ];
    }

    function test_shopping(data) {
        const list = Shopping.needed(data.all.map((entry, at) => meal("R" + at, "2027-01-02", "dinner")), data.all.map((entry, at) => recipe("R" + at, { ingredients: [entry] })));

        compare(list.things.length, 1);
        compare(list.things[0].said, data.said);
        if (data.tag !== "two sizes")
            compare(list.things[0].name, data.name);
    }

    function test_the_shop_data() {
        return ["ripe tomatoes>Vegetables and fruit", "tomato paste>Dry and tins", "red pepper>Vegetables and fruit", "pepper>Oil, spices and baking", "black pepper>Oil, spices and baking",
            "beef for stewing>Meat and fish", "beef stock>Dry and tins", "eggs>Dairy and eggs", "egg noodles>Dry and tins", "coconut milk>Dry and tins", "bay leaves>Oil, spices and baking",
            "cloves>Oil, spices and baking", "garlic>Vegetables and fruit", "garlic powder>Oil, spices and baking", "nutmeg>Oil, spices and baking", "potatoes>Vegetables and fruit",
            "potato starch>Oil, spices and baking", "green beans>Vegetables and fruit", "kidney beans>Dry and tins", "butternut squash>Vegetables and fruit", "sweet potatoes>Vegetables and fruit",
            "red wine>Drinks", "red wine vinegar>Oil, spices and baking", "breadcrumbs>Dry and tins", "fresh thyme>Vegetables and fruit", "dried thyme>Oil, spices and baking",
            "cherry tomatoes>Vegetables and fruit", "cream cheese>Dairy and eggs", "ham>Meat and fish", "a candle>Other things"].map(line => ({ tag: line, name: line.split(">")[0], aisle: line.split(">")[1] }));
    }

    function test_the_shop(data) {
        compare(Shopping.aisle(data.name), data.aisle);
    }

    function test_enough() {
        const thing = Shopping.needed([meal("R", "2027-01-02", "dinner")], [recipe("R", { ingredients: [some(1, "", "onion")] })]).things;
        const had = (count, unit, name) => [Object.assign(some(count, unit, name), { text: (count + " " + unit + " " + name), done: true, own: false })];

        // Two were bought, one was cooked: nobody has to go again.
        verify(Shopping.rows(thing, had(2, "", "onions"), [])[0].done);
        verify(!Shopping.rows(thing, had(200, "g", "onions"), [])[0].done);
        compare(Shopping.rows(thing, had(200, "g", "onions"), [])[0].before, "200 g onions");
        const beef = [Object.assign({}, thing[0], { key: "beef", name: "beef", count: 1500, unit: "g", said: "1.5 kg", text: "1.5 kg beef" })];

        verify(Shopping.rows(beef, had(1.5, "kg", "beef"), [])[0].done);
        compare(Shopping.rows(beef, had(1, "kg", "beef"), [])[0].before, "1 kg beef");
        verify(!Shopping.rows(beef, had(1, "kg", "pork"), [])[0].before);
        // Of butter or oil one is enough.
        compare(Shopping.atHome("lard or frying oil", ["Oil", "salt", "lard"]), ["Oil", "lard"]);
        compare(Shopping.atHome("red pepper", ["pepper"]), null);
        verify(Shopping.isWater("lukewarm water") && !Shopping.isWater("sparkling water") && !Shopping.isWater("watermelon"));
    }

    function test_shopping_list() {
        const shelf = page();
        const list = findChild(shelf, "list");
        const state = findChild(shelf, "state");

        kitchen.recipes = kitchen.recipes.map(one => one.title !== "Goulash" ? one : Object.assign({}, one, { ingredients: [some(1, "kg", "beef"), some(500, "ml", "water"), some(1, "tsp", "salt"), some(2, "", "onions")] }));
        kitchen.meals = [meal("Goulash", "2027-01-02", "dinner", { amount: "2×" }), meal("Goulash", "2027-01-03", "lunch", { cook: false }), meal("Pancakes", "2027-01-04", "breakfast"), meal("Goulash", "2027-01-09", "dinner")];
        keyClick("l", Qt.ControlModifier);
        verify(shelf.listing && list.visible);
        // What is left over is not bought again, and neither is next week. Pancakes has no ingredients.
        compare(shelf.rows.map(row => row.text), ["4 onions", "2 kg beef", "2 tsp salt"]);
        compare(shelf.needs.missing, ["Pancakes"]);
        compare(findChild(shelf, "week").period, { first: 0, last: 6 });
        compare(shelf.listDays, "2 to 8 January");
        verify(state.text.includes("Not in Logseq yet"));
        compare(kitchen.encoded, "Shopping for 2 to 8 January\n\nVegetables and fruit\n- 4 onions\n\nMeat and fish\n- 2 kg beef");
        // The first tick saves the list.
        keyClick(Qt.Key_Space);
        compare(kitchen.asked, ['list --day 2027-01-02 -- {"title":"2 to 8 January 2027","groups":[["Vegetables and fruit",[["4 onions",false]]],["Meat and fish",[["2 kg beef",false]]]]}', "tick --day 2027-01-02 -- 4 onions"]);
        const there = (count, unit, name, done, own) => Object.assign(some(count, unit, name), { text: ((count || "") + " " + unit + " " + name).trim().replace("  ", " "), done: done, own: own });
        const saved = (...entries) => kitchen.shopping = Object.assign({}, kitchen.shopping, { lists: { "2027-01-02": entries } });

        kitchen.asked = [];
        saved(there(4, "", "onions", true, false), there(2, "kg", "beef", false, false), there(null, "", "coffee", false, true));
        verify(state.text.startsWith("In Logseq"));
        compare(shelf.rows.map(row => row.text + row.done), ["4 onionstrue", "2 kg beeffalse", "coffeefalse", "2 tsp saltfalse"]);
        verify(!kitchen.encoded.includes("onions") && kitchen.encoded.endsWith("Also\n- coffee"));
        keyClick(Qt.Key_Space);
        keyClick(Qt.Key_Down);
        keyClick("h");
        keyClick(Qt.Key_Delete);
        verify(kitchen.complaint.startsWith("beef is for Goulash"));
        verify(state.text.startsWith("beef is for Goulash"));
        keyClick(Qt.Key_Down);
        keyClick(Qt.Key_Delete);
        keyClick(Qt.Key_Down);
        keyClick("h");
        keyClick(Qt.Key_Space);
        compare(kitchen.asked, ["untick --day 2027-01-02 -- 4 onions", "home -- beef", "drop --day 2027-01-02 -- coffee", "buy -- salt", "also --day 2027-01-02 -- salt"]);
        // For fewer days: now it is another list than the saved one.
        kitchen.asked = [];
        keyClick(Qt.Key_Left);
        compare(shelf.lastDay, 5);
        compare(shelf.listDays, "2 to 7 January");
        kitchen.meals = [meal("Goulash", "2027-01-02", "dinner")];
        verify(state.text.includes("not what you saved"));
        compare(shelf.rows[0].text, "2 onions");
        verify(shelf.rows[0].done);
        keyClick("s", Qt.ControlModifier);
        verify(kitchen.asked[0].includes('[["2 onions",true]]'));
        keyClick(Qt.Key_Escape);
        verify(!shelf.listing);
        compare(shelf.current.title, "Goulash");
    }

    function test_own_things_copy_and_print() {
        const shelf = page();
        const list = findChild(shelf, "list");
        const state = findChild(shelf, "state");

        keyClick("l", Qt.ControlModifier);
        compare(shelf.rows.length, 0);
        for (const wanted of ["c", "p", "s"]) {
            keyClick(wanted, Qt.ControlModifier);
            verify(kitchen.complaint.length > 0);
        }
        compare(kitchen.asked.length, 0);
        keyClick("a");
        const line = findChild(shelf, "more");

        verify(line.activeFocus);
        // All of them are letters here.
        for (const letter of "ham a-h")
            keyClick(letter);
        keyClick(Qt.Key_Return);
        compare(kitchen.asked[1], "also --day 2027-01-02 -- ham a-h");
        verify(shelf.adding);
        compare(line.text, "");
        keyClick(Qt.Key_Escape);
        verify(!shelf.adding && shelf.listing);
        kitchen.shopping = Object.assign({}, kitchen.shopping, { lists: { "2027-01-02": [{ text: "tea", said: "", count: null, unit: "", name: "tea", done: false, own: true }] } });
        kitchen.asked = [];
        keyClick("c", Qt.ControlModifier);
        compare(kitchen.copied, "Shopping for 2 to 8 January\n\nAlso\n- tea");
        verify(state.text.startsWith("Copied"));
        // It asks first, and remembers the printer.
        keyClick("p", Qt.ControlModifier);
        verify(state.text.includes("‹ Office ›"));
        keyClick(Qt.Key_Escape);
        compare(shelf.printerAt, -1);
        verify(shelf.listing);
        keyClick("p", Qt.ControlModifier);
        keyClick(Qt.Key_Right);
        verify(state.text.includes("‹ Home ›"));
        compare(kitchen.asked.length, 0);
        keyClick(Qt.Key_Return);
        verify(kitchen.asked[0].startsWith('print --printer Home -- {"title":"Shopping for 2 to 8 January"'));
        keyClick("p", Qt.ControlModifier);
        verify(state.text.includes("‹ Home ›"));
        keyClick(Qt.Key_Escape);
        kitchen.printers = [];
        keyClick("p", Qt.ControlModifier);
        verify(kitchen.complaint.includes("no printer"));
        kitchen.printers = ["Office", "Home"];
        // Every way out of it.
        keyClick("w", Qt.ControlModifier);
        verify(shelf.walking && !shelf.listing);
        keyClick("l", Qt.ControlModifier);
        verify(!shelf.walking && shelf.listing);
        keyClick("2", Qt.ControlModifier);
        verify(!shelf.listing);
        compare(shelf.current.title, "Pancakes");
        keyClick("l", Qt.ControlModifier);
        keyClick("f", Qt.ControlModifier);
        verify(!shelf.listing);
        keyClick("g");
        compare(shelf.query, "g");
        keyClick("l", Qt.ControlModifier);
        keyClick("r", Qt.ControlModifier);
        verify(shelf.large && !shelf.listing);
        keyClick("l", Qt.ControlModifier);
        verify(!shelf.large && shelf.listing);
    }

    // The next question, as the tool sends it.
    function question(text, more) {
        const was = kitchen.interview.now();

        kitchen.interview.arrive(Object.assign({}, was, { title: "Waffles", have: [{ amount: "2", name: "eggs" }, { amount: "?", name: "milk" }], turns: was.turns.concat([{ question: text, answer: "" }]) }, more));
    }

    function test_tell_a_recipe() {
        const shelf = page();
        const talk = findChild(shelf, "talk");
        const line = findChild(shelf, "answer");

        // What you looked for and do not have is the first thing you said.
        shelf.open("waffles", "");
        keyClick("t", Qt.ControlModifier);
        verify(shelf.talking && talk.visible && line.activeFocus);
        compare([line.text, shelf.query], ["waffles", ""]);
        verify(findChild(talk, "state").text.includes("Your answers go to claude."));
        keyClick(":");
        keyClick("+");
        keyClick(Qt.Key_Return, Qt.ShiftModifier);
        keyClick("2");
        compare(line.text, "waffles:+\n2");
        verify(!findChild(shelf, "palette").shown);
        keyClick(Qt.Key_Return);
        compare(kitchen.wanted.length, 1);
        compare([kitchen.wanted[0][0], kitchen.wanted[0][2]], ["ask", "waffles:+\n2"]);

        // One question at a time, and no typing before it is there.
        verify(kitchen.interview.asking && findChild(talk, "thinking").visible);
        keyClick("x");
        keyClick(Qt.Key_Return);
        compare([kitchen.wanted.length, line.text], [1, "waffles:+\n2"]);
        question("How much milk?");
        compare([line.text, findChild(talk, "question").text, kitchen.interview.title], ["", "How much milk?", "Waffles"]);

        // Nothing is an answer as well. Without the AI it stays as it was.
        keyClick(Qt.Key_Return);
        compare(kitchen.wanted[1].slice(2), ["waffles:+\n2", ""]);
        kitchen.interview.arrive(null);
        compare(findChild(talk, "question").text, "How much milk?");
        verify(!kitchen.interview.asking);

        keyClick(Qt.Key_Up);
        compare([line.text, kitchen.interview.talk.turns.length], ["waffles:+\n2", 1]);
        keyClick(Qt.Key_Return);
        question("How hot?", { enough: true });
        verify(findChild(talk, "state").text.startsWith("This is enough"));

        // Later, from where you were.
        keyClick("h");
        keyClick(Qt.Key_Escape);
        verify(!shelf.talking && !talk.visible);
        keyClick("t", Qt.ControlModifier);
        compare(line.text, "h");
        spy.target = shelf;
        spy.signalName = "tellRequested";
        spy.clear();
        keyClick(Qt.Key_Return, Qt.ControlModifier);
        compare(spy.count, 1);
        compare(spy.signalArguments[0][0].turns.map(turn => turn.answer), ["waffles:+\n2", "h"]);
        verify(!shelf.talking && shelf.isIdle && kitchen.interview.talk === null);
    }

    function test_a_talk_waits() {
        const shelf = page();
        const talk = findChild(shelf, "talk");
        const line = findChild(shelf, "answer");
        const interview = kitchen.interview;

        keyClick("t", Qt.ControlModifier);
        keyClick(Qt.Key_Return);
        verify(findChild(talk, "state").text.startsWith("Type the name of the dish"));
        keyClick(Qt.Key_Return, Qt.ControlModifier);
        verify(shelf.talking && findChild(talk, "state").text.startsWith("You have told nothing yet"));
        keyClick(Qt.Key_Up);
        keyClick("n", Qt.ControlModifier);
        compare(kitchen.wanted, []);

        // Kept when you pause, and before another one begins.
        keyClick("a");
        tryCompare(kitchen, "wanted", [["hold", interview.talk.id, "a"]], 2000);
        keyClick("b");
        const old = interview.talk.id;

        wait(2);
        keyClick("n", Qt.ControlModifier);
        compare(kitchen.wanted[1], ["hold", old, "ab"]);
        verify(interview.talk.id !== old && line.text === "" && shelf.talking);

        // The question for the old one comes too late.
        interview.arrive({ id: old, title: "Old", turns: [{ question: "?", answer: "" }], have: [], enough: false });
        compare(interview.title, "");

        keyClick("c");
        shelf.forgetTalk();
        compare(kitchen.wanted[2].slice(0, 1).concat(kitchen.wanted[2].slice(2)), ["forget", "c"]);
        verify(!shelf.talking && interview.talk === null);

        // One from the disk, and what is here is newer.
        interview.take({ id: "1", title: "Soup", turns: [{ question: "?", answer: "leeks" }], have: [], enough: false });
        interview.take({ id: "2", title: "Cake", turns: [{ question: "?", answer: "" }], have: [], enough: false });
        keyClick("t", Qt.ControlModifier);
        compare([interview.title, line.text], ["Soup", "leeks"]);
        // The other places, from here.
        keyClick("l", Qt.ControlModifier);
        verify(shelf.listing && !shelf.talking);
        keyClick("t", Qt.ControlModifier);
        keyClick("w", Qt.ControlModifier);
        verify(shelf.walking && !shelf.talking);
        keyClick("t", Qt.ControlModifier);
        verify(!shelf.walking && shelf.talking && line.activeFocus);
        keyClick("/", Qt.ControlModifier);
        verify(findChild(shelf, "palette").shown);
        keyClick(Qt.Key_Escape);
        verify(line.activeFocus);
    }

    function test_how_was_it() {
        const shelf = page();
        const cooked = more => meal("Goulash", "2027-01-02", "dinner", Object.assign({ done: true }, more));

        kitchen.meals = [meal("Goulash", "2027-01-02", "dinner")];
        keyClick("w", Qt.ControlModifier);
        shelf.dayAt = 0;
        keyClick(Qt.Key_Space);
        compare(kitchen.asked, ["cooked -- Goulash 2027-01-02"]);
        kitchen.meals = [cooked()];
        const line = findChild(shelf, "line");

        verify(line.activeFocus);
        // Digits, spaces and a minus are words here.
        for (const letter of "2 tbsp - less")
            keyClick(letter);
        keyClick(Qt.Key_Up);
        keyClick(Qt.Key_Up);
        keyClick(Qt.Key_Tab);
        keyClick(Qt.Key_Return);
        compare(kitchen.asked[1], "rate --stars 2 --note=2 tbsp - less -- Goulash 2027-01-02");
        compare(shelf.about, null);
        verify(shelf.walking);
        // N has what you said, and the same again changes nothing.
        kitchen.meals = [cooked({ stars: 2, note: "less salt" })];
        keyClick("n");
        compare(line.text, "less salt");
        compare(findChild(shelf, "week").stars, 2);
        keyClick(Qt.Key_Return);
        compare(kitchen.asked.length, 2);
        // Space takes it back and asks nothing.
        keyClick(Qt.Key_Space);
        compare(kitchen.asked[2], "uncooked -- Goulash 2027-01-02");
        compare(shelf.about, null);
        keyClick("5");
        compare(findChild(shelf, "week").stars, 5);
        // It did not work: the keys are the page's again, and the next one takes the reason away.
        kitchen.complaint = "No.";
        compare(shelf.about, null);
        keyClick(Qt.Key_Escape);
        keyClick("x");
        compare(shelf.query, "x");
    }

    function test_a_draft_cannot_be_planned() {
        const shelf = page();

        shelf.open("tea");
        keyClick("d", Qt.ControlModifier);
        verify(!shelf.walking);
        verify(kitchen.complaint.includes("is a draft"));
        compare(findChild(shelf, "told").text, kitchen.complaint);
        keyClick(Qt.Key_Left);
        compare(kitchen.complaint, "");
    }

    function test_save_a_draft() {
        const shelf = page();

        // A page has nothing to save.
        keyClick("s", Qt.ControlModifier);
        compare(kitchen.asked.length, 0);
        verify(kitchen.complaint.includes("already"));
        keyClick(Qt.Key_Right);
        keyClick(Qt.Key_Right);
        compare(shelf.current.title, "Tea");
        keyClick("s", Qt.ControlModifier);
        compare(kitchen.asked, ["save -- Tea"]);
        // Or as in vim; the words you searched for stay.
        keyClick(":");
        verify(findChild(shelf, "palette").shown);
        keyClick("w");
        keyClick(Qt.Key_Return);
        compare(kitchen.asked, ["save -- Tea", "save -- Tea"]);
        verify(!findChild(shelf, "palette").shown);
        compare(shelf.query, "");
        // You stay at it, and then it can be planned.
        kitchen.recipes = kitchen.recipes.slice(0, 2).concat([recipe("Tea", {})]);
        compare(shelf.current.title, "Tea");
        keyClick("d", Qt.ControlModifier);
        verify(shelf.walking);
    }

    function test_go_to_the_new_one() {
        const shelf = page();

        shelf.open("https://x.y/beet");
        keyClick(Qt.Key_Return);
        verify(shelf.isIdle);
        shelf.awaited = "draft Beetroot";
        // It is not there yet.
        kitchen.recipes = kitchen.recipes.slice();
        compare(shelf.current.title, "Goulash");
        kitchen.recipes = kitchen.recipes.concat([recipe("Beetroot", { draft: true })]);
        compare(shelf.current.title, "Beetroot");
        // You went on meanwhile, so it leaves you alone.
        keyClick(Qt.Key_Left);
        verify(!shelf.isIdle);
        const title = shelf.current.title;

        kitchen.recipes = kitchen.recipes.slice();
        compare(shelf.current.title, title);
        shelf.open("", "draft Soup");
        kitchen.recipes = kitchen.recipes.concat([recipe("Soup", { draft: true })]);
        compare(shelf.current.title, "Soup");
    }

    function test_commands() {
        const shelf = page();
        const palette = findChild(shelf, "palette");
        const does = words => {
            keyClick("/", Qt.ControlModifier);
            for (const letter of words)
                keyClick(letter);
            keyClick(Qt.Key_Return);
        };

        does("breakf");
        compare(titles(shelf), "Pancakes");
        does("plan");
        verify(shelf.walking);
        compare(shelf.hand.title, "Pancakes");
        // The same from in there.
        does(":plan");
        verify(!shelf.walking);
        does("more");
        compare(shelf.factor, 1.25);
        does("full");
        verify(shelf.large);
        does("show all");
        verify(shelf.large);
        does("full");
        verify(!shelf.large);
        does("zzz");
        verify(palette.shown);
        keyClick(Qt.Key_Escape);
        verify(!palette.shown);
        spy.target = shelf;
        spy.signalName = "closeRequested";
        spy.clear();
        does("q");
        compare(spy.count, 1);
        // A link has its own colon.
        for (const letter of "https://x.y")
            keyClick(letter);
        compare(shelf.query, "https://x.y");
        verify(!palette.shown);
    }

    function test_the_mouse_plans_too() {
        const shelf = page();
        const week = findChild(shelf, "week");
        const click = (day, which) => mouseClick(week, week.labelWidth + (day + 0.5) * week.dayWidth, week.rowsY + (which + 0.5) * week.rowHeight);

        kitchen.meals = [meal("Pancakes", "2027-01-02", "breakfast")];
        click(0, 0);
        verify(shelf.walking);
        compare(shelf.current.title, "Pancakes");
        click(0, 0);
        verify(shelf.large);
        shelf.large = false;
        shelf.leave();
        keyClick("d", Qt.ControlModifier);
        click(2, 1);
        compare(kitchen.asked, ["plan --day 2027-01-04 --meal lunch -- Goulash"]);
    }

    function test_nothing_there() {
        kitchen.recipes = [];
        const shelf = page();

        compare(shelf.current, null);
        keyClick(Qt.Key_Return);
        keyClick("+");
        keyClick(Qt.Key_Down);
        keyClick("o", Qt.ControlModifier);
        keyClick("d", Qt.ControlModifier);
        verify(!shelf.walking);
        verify(!shelf.large);
    }
}
