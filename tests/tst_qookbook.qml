import QtQuick
import QtTest
import "../components"
import "../modules/qookbook"
import "../modules/qookbook/QookbookAmounts.js" as Amounts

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
        readonly property QtObject modules: QtObject {
            readonly property QtObject qyuiLook: QtObject {}
            readonly property QtObject platen: QtObject {
                readonly property string calendarCapsFamily: "sans"
                readonly property string fontFamily: "monospace"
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
        property string error: ""
        property bool loading: false
        property bool adding: false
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
            ingredients: [], steps: [], tips: [], mine: [], diagram: null, words: title
        }, more);
    }

    function node(key, col) {
        return { key: key, text: key, shape: "step", time: "", colour: "", bare: false, strong: false, lane: -1, line: col, along: col, col: col, row: 0, span: 1 };
    }

    function init() {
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

    function test_nothing_there() {
        kitchen.recipes = [];
        const shelf = page();

        compare(shelf.current, null);
        keyClick(Qt.Key_Return);
        keyClick("+");
        keyClick(Qt.Key_Down);
        keyClick("o", Qt.ControlModifier);
        verify(!shelf.large);
    }
}
