import QtQuick
import "../../components"
import "../kip"
import "../places"
import "../platen"
import "../platen/PlatenWords.js" as Words
import "QookbookAmounts.js" as Amounts
import "QookbookMeals.js" as Meals
import "QookbookShopping.js" as Shopping

// The recipes on their shelves with the week of meals below, and the chosen one beside them in full: half
// and half. Type to search, Enter shows one over the whole page, Ctrl+D puts it on a day; or stand on a
// day and choose what to put there; or drag it. Hold Ctrl or Alt, and the keys show themselves, as in Places.
//
// No Quickshell in here, so qmltestrunner can load it: tests/tst_qookbook.qml. `service` has
// { recipes, meals, error, complaint, loading, adding, change(words) }.
Item {
    id: rootQookbookBody

    required property QtObject st
    required property QtObject service
    required property QreepEntrance entrance

    property int selected: 0
    // Kept while the list changes under it.
    property string selectedPage: ""
    // A recipe that is not in the list yet, as selectedPage has it: go there when it comes.
    property string awaited: ""
    // You gave it a new recipe and have not touched a key since.
    property bool isIdle: false
    property int filterAt: 0
    property int orderAt: 0
    // For more or fewer people, until you go to another recipe.
    property real factor: 1
    // One recipe over the whole page.
    property bool large: false
    property real grown: large ? 1 : 0

    readonly property var filters: [
        { name: "all", test: () => true },
        { name: "breakfast", test: recipe => recipe.meals.includes("breakfast") },
        { name: "lunch", test: recipe => recipe.meals.includes("lunch") },
        { name: "dinner", test: recipe => recipe.meals.includes("dinner") },
        { name: "up to 30 min", test: recipe => isQuick(recipe) },
        { name: "not cooked yet", test: recipe => !recipe.draft && !cooked[recipe.page] }
    ]
    readonly property var orders: [
        { name: "title", compare: (a, b) => a.title.localeCompare(b.title) },
        // Without a time goes last.
        { name: "quickest", compare: (a, b) => (a.minutes || 1e6) - (b.minutes || 1e6) || a.title.localeCompare(b.title) }
    ]
    readonly property var folded: service.recipes.reduce((all, recipe) => Object.assign(all, { [idOf(recipe)]: Words.fold(recipe.words) }), {})
    readonly property alias query: input.text
    readonly property var typed: Words.fold(input.text).trim().split(" ").filter(word => word.length > 0)
    // A new recipe, pasted: a link, a file, or all of its text. recipe_source.py looks closer.
    readonly property bool isText: !/https?:\/\/\S/i.test(input.text) && (input.text.trim().includes("\n") || input.text.trim().split(/\s+/).length >= 20)
    readonly property bool isSource: isText || /https?:\/\/\S|^(file:\/\/|[~\/]).*\.(pdf|html?|txt|md)$/i.test(input.text.trim())
    readonly property var matching: isSource ? [] : service.recipes.filter(recipe => typed.every(word => (folded[idOf(recipe)] || "").includes(" " + word)))
    readonly property var results: matching.filter(filters[filterAt].test).sort(orders[orderAt].compare)
    readonly property var onShelf: results[selected] || null

    // The week below the shelves. Days are numbers, see QookbookMeals.js.
    property int today: 0
    property int week: 0
    // The keys walk through it, with a recipe to put down or only to look.
    property bool walking: false
    property var hand: null
    // The planned meal in that hand, when it only goes to another day.
    property var moving: null
    // The other way round: the place is chosen, and now the shelf has the keys.
    property bool choosing: false
    // What the mouse carries: { title, cover, key of the planned meal or "" }, where it is, and over which day.
    property var dragged: null
    property point dragAt
    property var dropAt: null
    readonly property var guide: dragged ? dropAt : walking || choosing ? { day: dayAt, meal: mealAt } : null
    // What stands where the recipe does: "", "list" or "talk".
    property string aside: ""
    // A recipe you tell from memory, see QookbookInterview.qml.
    readonly property bool talking: aside === "talk"
    readonly property QtObject interview: service.interview
    // The shopping list. It is for the days from today, or the first of the
    // week, to lastDay, which counts from 0 as dayAt does.
    readonly property bool listing: aside === "list"
    property int lastDay: 6
    property int rowAt: 0
    // You are typing something that no recipe needs.
    property bool adding: false
    // The printer you are asked about, or -1.
    property int printerAt: -1
    readonly property var savedList: service.shopping.lists[Meals.iso(week)] || null
    readonly property int firstDay: Math.max(0, today - week)
    readonly property var period: listing ? { first: firstDay, last: lastDay } : null
    readonly property var needs: listing ? Shopping.needed(Shopping.meals(service.meals, week + firstDay, week + lastDay), service.recipes) : { things: [], dishes: [], missing: [] }
    readonly property var rows: listing ? Shopping.rows(needs.things, savedList, service.shopping.home) : []
    readonly property var row: rows[rowAt] || null
    readonly property bool isListSaved: Shopping.isSaved(rows, savedList)
    readonly property string listDays: !listing ? "" : firstDay > lastDay ? "these days are over" : Meals.stretch(week + firstDay, week + lastDay, today)
    readonly property string listWords: Shopping.words("Shopping for " + listDays, rows)
    // Ctrl or Alt, while it is held.
    property int held: 0
    readonly property bool showsKeys: held !== 0 && !large && !about && !adding && !palette.shown && !openWith.showing
    readonly property bool isAwake: Window.active
    // The meal you say something about, or null.
    property var about: null
    property int dayAt: 0
    property int mealAt: 2
    // Soup and a main dish can be one meal.
    property int dishAt: 0
    readonly property var cooked: service.meals.filter(meal => meal.done && meal.cook).reduce((all, meal) => Object.assign(all, { [meal.page]: true }), {})
    readonly property string place: week + dayAt + " " + mealAt
    readonly property var dishes: walking && !hand ? Meals.at(service.meals, week + dayAt, mealAt) : []
    readonly property var meal: dishes[Math.min(dishAt, dishes.length - 1)] || null

    readonly property var current: hand || recipeOf(meal) || onShelf
    readonly property var story: current && !current.draft ? Meals.history(service.meals, current.page, today) : null

    readonly property int cardsY: 150
    readonly property int cardsHeight: frame.height - cardsY - 62
    readonly property int half: Math.floor((frame.width - 28) / 2)
    readonly property int perRow: Math.max(1, Math.floor((half - 60) / 196))
    readonly property int cellWidth: Math.floor((half - 60) / perRow)
    readonly property int photoHeight: Math.round((cellWidth - 24) * 0.82)

    signal closeRequested
    // The link of a recipe, the path of a file, or the recipe itself.
    signal addRequested(string source)
    // A draft from your answers.
    signal tellRequested(var talk)
    // Its page with one of KIP's openers, or with Platen.
    signal openRequested(var recipe, var option)

    clip: true

    onCurrentChanged: {
        if (!current)
            large = false;
    }
    onOnShelfChanged: {
        if (onShelf && idOf(onShelf) !== selectedPage)
            selectedPage = idOf(onShelf);
    }
    onPlaceChanged: dishAt = 0
    onDishesChanged: dishAt = Math.max(0, Math.min(dishAt, dishes.length - 1))
    onMealChanged: {
        if (walking && !hand)
            factor = meal && recipeOf(meal) ? Amounts.factor(recipeOf(meal), meal.amount) : 1;
    }
    onSelectedPageChanged: factor = 1
    onWalkingChanged: {
        if (walking)
            aside = "";
        home();
    }
    onAsideChanged: {
        rowAt = 0;
        adding = false;
        printerAt = -1;
        if (aside === "list")
            service.findPrinters();
        home();
    }
    onWeekChanged: {
        lastDay = 6;
        rowAt = 0;
    }
    onRowsChanged: rowAt = Math.max(0, Math.min(rowAt, rows.length - 1))
    onListWordsChanged: service.encode(listWords)
    // The release goes to another window when this one loses the keyboard.
    onIsAwakeChanged: held = 0
    Keys.onReleased: event => {
        if (event.key === held)
            held = 0;
    }
    onResultsChanged: {
        const at = results.findIndex(recipe => idOf(recipe) === (awaited || selectedPage));

        if (awaited && at < 0)
            return;
        awaited = "";
        // A draft that was saved is a page now.
        select(at >= 0 ? at : Math.max(0, results.findIndex(recipe => "draft " + recipe.page === selectedPage)));
    }

    // The reason stands where the question was.
    Connections {
        target: rootQookbookBody.service

        function onComplaintChanged() {
            if (rootQookbookBody.service.complaint && rootQookbookBody.about)
                rootQookbookBody.hush();
        }
    }

    Behavior on grown {
        NumberAnimation {
            duration: 420
            easing.type: Easing.InOutCubic
        }
    }

    // A draft may have the name of a page.
    function idOf(recipe): string {
        return (recipe.draft ? "draft " : "") + recipe.page;
    }

    function isQuick(recipe): bool {
        return recipe.minutes > 0 && recipe.minutes <= 30;
    }

    function select(index) {
        selected = Math.max(0, Math.min(index, results.length - 1));
        selectedPage = results[selected] ? idOf(results[selected]) : "";
        list.positionViewAtIndex(Math.floor(selected / perRow), ListView.Contain);
    }

    // `page` is where you were, as selectedPage had it, or empty.
    function open(query, page) {
        input.text = query;
        filterAt = 0;
        large = false;
        walking = false;
        choosing = false;
        aside = "";
        hand = null;
        moving = null;
        dragged = null;
        about = null;
        service.complaint = "";
        arrive(new Date());
        const at = results.findIndex(recipe => idOf(recipe) === page);

        select(Math.max(0, at));
        awaited = at < 0 && page ? page : "";
        isIdle = false;
        input.forceActiveFocus();
    }

    function arrive(date) {
        today = Meals.ofDate(date);
        week = Meals.opening(today, st.myWeek, st.weekStart);
    }

    function recipeOf(meal): var {
        return meal ? service.recipes.find(recipe => !recipe.draft && recipe.page === meal.page) || null : null;
    }

    // Into the week, with a recipe to put on a day, or null to look around.
    function walk(recipe) {
        if (refuses(recipe))
            return;
        if (recipe) {
            const place = Meals.free(service.meals, week, today, recipe.meals);

            dayAt = place.day - week;
            mealAt = place.meal;
        } else if (today >= week && today < week + 7) {
            dayAt = today - week;
        }
        large = false;
        choosing = false;
        hand = recipe;
        walking = true;
    }

    function refuses(recipe): bool {
        if (!recipe || !recipe.draft)
            return false;
        service.complaint = recipe.title + " is a draft, so Logseq has no page for it yet and it cannot be planned. Save it first: Ctrl+S.";
        return true;
    }

    // To the shelf; or, when a meal was only to go to another day, back to looking around.
    function leave() {
        if (!hand)
            factor = 1;
        walking = moving !== null;
        hand = null;
        moving = null;
    }

    // The keyboard goes to the search, or to the week.
    function home() {
        // `listing` and `talking` are behind while this comes from a change of `aside`.
        if (aside === "talk")
            told.takeFocus();
        else
            (walking || aside ? hands : input).forceActiveFocus();
    }

    // For the place you are at, something from the shelf.
    function choose() {
        large = false;
        hand = null;
        moving = null;
        walking = false;
        aside = "";
        input.text = "";
        choosing = true;
    }

    // Back to that place.
    function chosen() {
        choosing = false;
        input.text = "";
        walking = true;
    }

    // To a place in this week, from anywhere.
    function go(day, which) {
        large = false;
        dayAt = day;
        mealAt = which;
        if (!choosing)
            walking = true;
    }

    function pickUp() {
        const recipe = recipeOf(meal);

        if (recipe) {
            moving = meal;
            hand = recipe;
        } else {
            service.complaint = "Logseq has no page " + meal.title + " any more, so the keys cannot move it. Drag it with the mouse.";
        }
    }

    // `left`: nobody cooks then, you eat what there is.
    function put(left) {
        const recipe = hand || onShelf;

        if (!recipe || refuses(recipe))
            return;
        if (moving)
            bring(moving.key, dayAt, mealAt);
        else
            plan(recipe, dayAt, mealAt, left);
        if (choosing)
            chosen();
        else
            leave();
    }

    function plan(recipe, day, which, left) {
        const amount = left || factor === 1 ? [] : ["--amount", Amounts.label(recipe, factor)];

        service.change(["plan", "--day", Meals.iso(week + day), "--meal", Meals.MEALS[which]].concat(amount, left ? ["--left"] : [], ["--", recipe.title]));
    }

    // A planned meal to another place.
    function bring(key, day, which) {
        if (!Meals.at(service.meals, week + day, which).some(one => one.key === key))
            service.change(["move", "--day", Meals.iso(week + day), "--meal", Meals.MEALS[which], "--", key]);
    }

    function lift(what) {
        service.complaint = "";
        dropAt = null;
        dragged = what;
    }

    function drag(from, x, y) {
        const there = planner.mapFromItem(from, x, y);

        dragAt = mapFromItem(from, x, y);
        dropAt = dragged ? planner.hit(there.x, there.y) : null;
    }

    // Beside the days nothing happens.
    function drop(done) {
        const what = dragged;
        const place = dropAt;

        dragged = null;
        dropAt = null;
        if (!done || !what || !place)
            return;
        if (what.key)
            bring(what.key, place.day, place.meal);
        else if (!refuses(what.recipe))
            plan(what.recipe, place.day, place.meal, false);
    }

    // `stars` is 0 when you did not say.
    function ask(stars) {
        about = Object.assign({}, meal, { stars: stars || meal.stars });
    }

    function answer(stars, note) {
        if (!meal || stars !== meal.stars || note.trim() !== meal.note)
            service.change(["rate", "--stars", String(stars), "--note=" + note.trim(), "--", about.key]);
        hush();
    }

    function hush() {
        about = null;
        home();
    }

    // Past the end is the next week.
    function pace(days) {
        const to = week + dayAt + days;

        week = Meals.weekOf(to, st.weekStart);
        dayAt = to - week;
    }

    function pick(day, which, dish) {
        const again = walking && dayAt === day && mealAt === which;

        if (about)
            hush();
        go(day, which);
        if (hand)
            put(false);
        else if (!choosing && again && !meal)
            choose();
        else if (!choosing && again && dish === dishAt)
            large = recipeOf(meal) !== null;
        else
            dishAt = dish;
    }

    function take() {
        if (isSource) {
            addRequested(input.text.trim());
            input.text = "";
            isIdle = true;
        } else if (choosing) {
            put(false);
        } else if (current) {
            large = true;
        }
    }

    function more(by) {
        if (current)
            factor = Amounts.step(current, factor, by);
    }

    function save() {
        if (listing && rows.length === 0)
            service.complaint = "Nothing is planned for these days, so there is no list to save. A writes something of your own on it.";
        else if (listing)
            saveList();
        else if (current && current.draft)
            service.change(["save", "--", current.page]);
        else if (current)
            service.complaint = current.title + " is a page in Logseq already, so there is nothing to save.";
    }

    // Takes the recipe into the week, or puts it back.
    function carry() {
        if (choosing)
            put(false);
        else if (hand)
            leave();
        else if (current)
            walk(current);
    }

    function toList() {
        large = false;
        // Twice when a meal was on its way to another day.
        while (walking)
            leave();
        choosing = false;
        aside = "list";
    }

    // What you were looking for and do not have is the first thing you say.
    function toTalk() {
        if (!interview.talk) {
            interview.begin(isSource ? "" : input.text.trim());
            if (!isSource)
                input.text = "";
        }
        large = false;
        while (walking)
            leave();
        choosing = false;
        aside = "talk";
    }

    function newTalk() {
        if (interview.talk && !interview.hasAnswer)
            return;
        interview.begin("");
        toTalk();
    }

    function forgetTalk() {
        interview.forget();
        aside = "";
    }

    function finishTalk() {
        if (!interview.hasAnswer) {
            service.complaint = "You have told nothing yet, so there is nothing to write down. Type the name of the dish and what goes in, then Ctrl+Enter.";
            return;
        }
        tellRequested(interview.leave());
        aside = "";
        isIdle = true;
    }

    function saveList() {
        service.change(["list", "--day", Meals.iso(week), "--", JSON.stringify({ title: Meals.stretch(week + Math.min(firstDay, lastDay), week + lastDay, 0), groups: Shopping.toSave(rows) })]);
    }

    // One thing on the saved list, which is written first when it is not what you see.
    function changeList(words) {
        if (!isListSaved)
            saveList();
        service.change([words[0], "--day", Meals.iso(week), "--", words[1]]);
    }

    function tickOff(place) {
        rowAt = place;
        if (!row)
            return;
        // At home, but not this time.
        if (row.home)
            addThing(row.name);
        else
            changeList([row.done ? "untick" : "tick", row.text]);
    }

    // It is always at home, or not any more.
    function keepAtHome() {
        if (row.own) {
            service.complaint = row.name + " is your own, so nothing but you puts it on the list. Delete takes it off.";
            return;
        }
        for (const name of row.home || [row.name])
            service.change([row.home ? "buy" : "home", "--", name]);
    }

    function addThing(text) {
        if (savedList)
            service.change(["also", "--day", Meals.iso(week), "--", text]);
        else
            changeList(["also", text]);
    }

    function dropThing() {
        if (row.own)
            service.change(["drop", "--day", Meals.iso(week), "--", row.text]);
        else
            service.complaint = row.name + " is for " + row.dishes.join(" and ") + ", so it stays. Space ticks it off, H says that it is always at home.";
    }

    function copyList() {
        toList();
        if (listWords.length === 0) {
            service.complaint = "There is nothing left to buy, so nothing was copied.";
            return;
        }
        service.copy(listWords);
        service.said = "Copied what is still to buy. Paste it into a mail or a note.";
    }

    function askPrinter() {
        toList();
        if (listWords.length === 0)
            service.complaint = "There is nothing left to buy, so there is nothing to print.";
        else if (service.printers.length === 0)
            service.complaint = "This computer knows no printer, so nothing was printed. Add one at http://localhost:631, or copy the list with Ctrl+C.";
        else
            printerAt = Math.max(0, service.printers.indexOf(st.qreep.config.get("qookbook.printer", "")));
    }

    function printList() {
        const printer = service.printers[printerAt];

        printerAt = -1;
        st.qreep.config.set("qookbook.printer", printer);
        service.said = "Sending it to " + printer + "…";
        service.change(["print", "--printer", printer, "--", JSON.stringify(Shopping.sheet("Shopping for " + listDays, needs.dishes, rows))]);
    }

    function show(filter) {
        filterAt = filter;
    }

    function turnOrder() {
        orderAt = (orderAt + 1) % orders.length;
    }

    function chooseOpener() {
        if (listing) {
            if (savedList)
                openPage({ page: "Shopping", path: service.shopping.path });
            else
                service.complaint = "This list is not in Logseq yet, so there is no page to open. Save it first: Ctrl+S.";
            return;
        }
        if (!current)
            return;
        if (current.draft) {
            openRequested(current, { id: "platen" });
            return;
        }
        openPage(current);
    }

    function openPage(page) {
        openWith.recipe = page;
        openWith.path = page.path;
        openWith.open();
    }

    component Small: Text {
        color: rootQookbookBody.st.dimColor
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.pixelSize: 15
    }

    component Caps: Text {
        color: rootQookbookBody.st.textColor
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.family: rootQookbookBody.st.capsFamily
        font.letterSpacing: 1
    }

    component Card: Rectangle {
        property int slot: 1
        property int offset: 0
        // The key that leads here, while Ctrl is held.
        property string cap: ""
        property bool isHere: false

        y: rootQookbookBody.cardsY + offset + rootQookbookBody.entrance.rise(slot)
        width: rootQookbookBody.half
        height: rootQookbookBody.cardsHeight
        opacity: rootQookbookBody.entrance.shown(slot)
        radius: 28
        color: rootQookbookBody.st.cardColor
        border.color: isHere ? Qt.alpha(rootQookbookBody.st.accentColor, 0.6) : rootQookbookBody.st.lineColor

        PlacesKeyCap {
            x: 28
            y: -height / 2
            z: 2
            pt: rootQookbookBody.st.keyCap
            shown: rootQookbookBody.showsKeys && rootQookbookBody.held === Qt.Key_Control
            text: parent.cap
        }
    }

    Item {
        id: page

        anchors.fill: parent
        layer.enabled: openWith.showing
        layer.effect: QySoften {
            amount: openWith.presence
        }

        // A click beside the cards closes the page.
        MouseArea {
            anchors.fill: parent
            enabled: !rootQookbookBody.large
            onClicked: rootQookbookBody.closeRequested()
        }

        Item {
            id: frame

            anchors.centerIn: parent
            width: Math.min(parent.width - rootQookbookBody.st.pageMargin * 2, rootQookbookBody.st.pageWidth)
            height: Math.min(parent.height - rootQookbookBody.st.pageMargin * 2, rootQookbookBody.st.pageHeight)
            opacity: 1 - rootQookbookBody.grown
            visible: opacity > 0

            MouseArea {
                anchors.fill: parent
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: rootQookbookBody.entrance.rise(0)
                spacing: 80
                opacity: rootQookbookBody.entrance.shown(0)

                Repeater {
                    model: rootQookbookBody.filters

                    Item {
                        id: headline

                        required property var modelData
                        required property int index
                        readonly property bool isChosen: index === rootQookbookBody.filterAt
                        readonly property int count: rootQookbookBody.matching.filter(modelData.test).length

                        width: Math.max(number.implicitWidth, caption.implicitWidth)
                        height: 116
                        opacity: isChosen ? 1 : 0.66

                        Text {
                            id: number

                            anchors.horizontalCenter: parent.horizontalCenter
                            color: rootQookbookBody.st.textColor
                            font.pixelSize: 64
                            font.weight: Font.Light
                            text: rootQookbookBody.entrance.count(headline.count, 0)
                        }
                        Text {
                            id: caption

                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 80
                            color: rootQookbookBody.st.textColor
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
                            color: rootQookbookBody.st.accentColor
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: rootQookbookBody.filterAt = headline.index
                        }
                    }
                }
            }

            Card {
                id: shelves

                cap: "^F"
                isHere: !rootQookbookBody.walking && !rootQookbookBody.aside
                height: rootQookbookBody.cardsHeight - rootQookbookBody.st.weekHeight - 16

                Rectangle {
                    x: 30
                    y: 22
                    width: parent.width - 60
                    height: 38
                    radius: 19
                    color: rootQookbookBody.st.fieldColor
                    border.color: shelves.isHere ? rootQookbookBody.st.accentColor : rootQookbookBody.st.lineColor

                    TextInput {
                        id: input

                        x: 22
                        width: parent.width - 44
                        anchors.verticalCenter: parent.verticalCenter
                        clip: true
                        color: rootQookbookBody.st.textColor
                        selectionColor: Qt.alpha(rootQookbookBody.st.accentColor, 0.3)
                        font.family: rootQookbookBody.st.machineFamily
                        font.pixelSize: 21

                        Keys.onPressed: event => rootQookbookBody.press(event)

                        Text {
                            visible: input.text.length === 0
                            color: rootQookbookBody.choosing ? rootQookbookBody.st.accentColor : rootQookbookBody.st.faintColor
                            font: input.font
                            text: rootQookbookBody.choosing ? "What for " + Meals.short(rootQookbookBody.week + rootQookbookBody.dayAt) + ", " + Meals.MEALS[rootQookbookBody.mealAt] + "?" : "Your recipes, or what is in the fridge"
                        }
                    }
                }

                ListView {
                    id: list

                    x: 30
                    y: 76
                    width: rootQookbookBody.perRow * rootQookbookBody.cellWidth
                    height: parent.height - y - 12
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: Math.ceil(rootQookbookBody.results.length / rootQookbookBody.perRow)
                    cacheBuffer: 4000

                    delegate: Item {
                        id: board

                        required property int index
                        readonly property int first: index * rootQookbookBody.perRow
                        readonly property var recipes: rootQookbookBody.results.slice(first, first + rootQookbookBody.perRow)

                        width: list.width
                        height: rootQookbookBody.photoHeight + 102

                        Rectangle {
                            y: rootQookbookBody.photoHeight + 10
                            width: board.recipes.length * rootQookbookBody.cellWidth
                            height: 7
                            gradient: Gradient {
                                GradientStop { position: 0; color: "#6b5138" }
                                GradientStop { position: 1; color: "#2e2218" }
                            }
                        }

                        Repeater {
                            model: board.recipes

                            Item {
                                id: cell

                                required property var modelData
                                required property int index
                                readonly property int place: board.first + index
                                readonly property bool isSelected: place === rootQookbookBody.selected

                                x: index * width
                                width: rootQookbookBody.cellWidth
                                height: board.height

                                QookbookPhoto {
                                    x: 12
                                    y: cell.isSelected ? 0 : 10
                                    width: parent.width - 24
                                    height: rootQookbookBody.photoHeight
                                    opacity: cell.isSelected ? 1 : 0.86
                                    st: rootQookbookBody.st
                                    recipe: cell.modelData

                                    Behavior on y {
                                        NumberAnimation {
                                            duration: 110
                                            easing.type: Easing.OutCubic
                                        }
                                    }
                                }
                                Rectangle {
                                    x: 12
                                    y: rootQookbookBody.photoHeight + 10
                                    width: parent.width - 24
                                    height: 3
                                    visible: cell.isSelected
                                    opacity: shelves.isHere ? 1 : 0.35
                                    color: rootQookbookBody.st.accentColor
                                }
                                Rectangle {
                                    id: tag

                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: rootQookbookBody.photoHeight + 24
                                    width: time.implicitWidth + 16
                                    height: 24
                                    radius: 3
                                    visible: time.text.length > 0
                                    color: cell.modelData.draft ? rootQookbookBody.st.textColor : rootQookbookBody.isQuick(cell.modelData) ? rootQookbookBody.st.quickColor : rootQookbookBody.st.accentColor

                                    Caps {
                                        id: time

                                        anchors.centerIn: parent
                                        color: rootQookbookBody.st.onAccentColor
                                        font.pixelSize: 17
                                        text: cell.modelData.draft ? "DRAFT" : cell.modelData.time.toUpperCase()
                                    }
                                }
                                Caps {
                                    y: rootQookbookBody.photoHeight + 56
                                    width: parent.width - 8
                                    horizontalAlignment: Text.AlignHCenter
                                    font.pixelSize: 18
                                    text: cell.modelData.title.toUpperCase()
                                }
                                PlacesKeyCap {
                                    x: 18
                                    y: 16
                                    pt: rootQookbookBody.st.keyCap
                                    shown: rootQookbookBody.showsKeys && rootQookbookBody.held === Qt.Key_Control && cell.place < 9
                                    text: "^" + (cell.place + 1)
                                }
                            }
                        }
                    }
                }

                // One for all of them: a photo may go while it is dragged.
                QookbookDrag {
                    objectName: "shelf"

                    function placeOf(x, y): int {
                        const column = Math.floor(x / rootQookbookBody.cellWidth);
                        const place = Math.floor((y + list.contentY - list.originY) / (rootQookbookBody.photoHeight + 102)) * rootQookbookBody.perRow + column;

                        return column < rootQookbookBody.perRow && place < rootQookbookBody.results.length ? place : -1;
                    }

                    anchors.fill: list
                    onTaken: (x, y) => {
                        const place = placeOf(x, y);

                        if (place < 0)
                            return;
                        rootQookbookBody.reach(place);
                        rootQookbookBody.lift({ title: rootQookbookBody.onShelf.title, cover: rootQookbookBody.onShelf.cover, key: "", recipe: rootQookbookBody.onShelf });
                    }
                    onMovedTo: (x, y) => rootQookbookBody.drag(this, x, y)
                    onLetGo: done => rootQookbookBody.drop(done)
                    onTapped: (x, y) => {
                        const place = placeOf(x, y);

                        if (place < 0)
                            return;
                        if (place === rootQookbookBody.selected && shelves.isHere)
                            rootQookbookBody.take();
                        else
                            rootQookbookBody.reach(place);
                    }
                }

                Small {
                    x: 32
                    y: 100
                    width: parent.width - 64
                    visible: text.length > 0
                    wrapMode: Text.Wrap
                    elide: Text.ElideNone
                    font.pixelSize: 18
                    lineHeight: 1.2
                    color: rootQookbookBody.service.error ? rootQookbookBody.st.errorColor : rootQookbookBody.st.textColor
                    text: rootQookbookBody.service.error ? rootQookbookBody.service.error + "\nClose and open Qookbook to try again."
                        : rootQookbookBody.results.length > 0 ? ""
                        : rootQookbookBody.isSource ? "Enter makes a draft of " + (rootQookbookBody.isText ? "the recipe in this text" : "this recipe") + ". Nothing is in Logseq before you save it."
                        : rootQookbookBody.service.loading && rootQookbookBody.service.recipes.length === 0 ? "Fetching the recipes…"
                        : rootQookbookBody.service.recipes.length === 0 ? "No recipes yet. Paste one and press Enter: its link, the path of a PDF, or all of its text. Or Ctrl+T: tell one from memory."
                        : rootQookbookBody.typed.length > 0 ? "No recipe has all of that. For a new one paste its link, the path of a PDF or its text, and press Enter. Is it only in your head? Ctrl+T asks you for it."
                        : "No recipes here. Tab shows the others."
                }
            }

            Card {
                offset: shelves.height + 16
                height: rootQookbookBody.st.weekHeight
                cap: "^W"
                isHere: rootQookbookBody.walking

                QookbookWeek {
                    id: planner

                    objectName: "week"
                    x: 30
                    y: 18
                    width: parent.width - 60
                    height: parent.height - 32
                    st: rootQookbookBody.st
                    meals: rootQookbookBody.service.meals
                    recipes: rootQookbookBody.service.recipes
                    start: rootQookbookBody.week
                    today: rootQookbookBody.today
                    guide: rootQookbookBody.guide
                    period: rootQookbookBody.period
                    dishAt: rootQookbookBody.dishAt
                    hand: rootQookbookBody.dragged || rootQookbookBody.hand || (rootQookbookBody.choosing ? rootQookbookBody.onShelf : null)
                    leaving: rootQookbookBody.dragged ? rootQookbookBody.dragged.key : rootQookbookBody.moving ? rootQookbookBody.moving.key : ""
                    showKeys: rootQookbookBody.showsKeys && rootQookbookBody.held === Qt.Key_Alt
                    about: rootQookbookBody.about
                    complaint: rootQookbookBody.aside ? "" : rootQookbookBody.service.complaint
                    onPicked: (day, meal, dish) => rootQookbookBody.pick(day, meal, dish)
                    onListRequested: {
                        if (rootQookbookBody.listing)
                            rootQookbookBody.aside = "";
                        else
                            rootQookbookBody.toList();
                    }
                    onLifted: meal => rootQookbookBody.lift({ title: meal.title, cover: coverOf(meal.title), key: meal.key })
                    onDragged: (x, y) => rootQookbookBody.drag(this, x, y)
                    onDropped: done => rootQookbookBody.drop(done)
                    onAnswered: (stars, note) => rootQookbookBody.answer(stars, note)
                    onDismissed: rootQookbookBody.hush()
                }
            }

            Card {
                id: side

                slot: 2
                cap: "^R"
                isHere: rootQookbookBody.aside !== ""
                x: rootQookbookBody.half + 28

                PlacesKeyCap {
                    x: listCap.x - width - 8
                    y: -height / 2
                    z: 2
                    pt: rootQookbookBody.st.keyCap
                    shown: listCap.shown
                    text: "^T  " + (rootQookbookBody.talking ? "back to the recipe" : rootQookbookBody.interview.title ? "go on with " + rootQookbookBody.interview.title : "tell a recipe")
                }
                PlacesKeyCap {
                    id: listCap

                    x: parent.width - width - 28
                    y: -height / 2
                    z: 2
                    pt: rootQookbookBody.st.keyCap
                    shown: rootQookbookBody.showsKeys && rootQookbookBody.held === Qt.Key_Control
                    text: rootQookbookBody.listing ? "^L  back to the recipe" : "^L  shopping list"
                }

                QookbookList {
                    objectName: "list"
                    anchors.fill: parent
                    anchors.margins: 30
                    visible: rootQookbookBody.listing
                    st: rootQookbookBody.st
                    title: rootQookbookBody.listDays
                    dishes: rootQookbookBody.needs.dishes
                    missing: rootQookbookBody.needs.missing
                    rows: rootQookbookBody.rows
                    current: rootQookbookBody.rowAt
                    isSaved: rootQookbookBody.isListSaved
                    wasSaved: rootQookbookBody.savedList !== null
                    code: rootQookbookBody.service.code
                    complaint: rootQookbookBody.service.complaint
                    news: rootQookbookBody.service.said
                    adding: rootQookbookBody.adding
                    printers: rootQookbookBody.service.printers
                    printerAt: rootQookbookBody.printerAt
                    showKeys: rootQookbookBody.showsKeys && rootQookbookBody.held === Qt.Key_Control
                    onTicked: index => rootQookbookBody.tickOff(index)
                    onAdded: text => rootQookbookBody.addThing(text)
                    onDismissed: {
                        rootQookbookBody.adding = false;
                        rootQookbookBody.home();
                    }
                }

                QookbookTalk {
                    id: told

                    objectName: "talk"
                    anchors.fill: parent
                    anchors.margins: 30
                    visible: rootQookbookBody.talking
                    st: rootQookbookBody.st
                    interview: rootQookbookBody.interview
                    ai: rootQookbookBody.service.ai
                    complaint: rootQookbookBody.service.complaint
                    showKeys: rootQookbookBody.showsKeys && rootQookbookBody.held === Qt.Key_Control
                    onKeyed: event => rootQookbookBody.press(event)
                }

                Item {
                    id: inner

                    readonly property var recipe: rootQookbookBody.current

                    anchors.fill: parent
                    anchors.margins: 30
                    visible: recipe !== null && !rootQookbookBody.aside
                    clip: true

                    QookbookPhoto {
                        id: photo

                        width: Math.round(parent.width * 0.36)
                        height: Math.round(width * 0.68)
                        st: rootQookbookBody.st
                        recipe: inner.recipe
                        capsPixelSize: 38
                        radius: 18

                        Column {
                            x: 10
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 10
                            spacing: 6

                            Repeater {
                                model: (inner.recipe && inner.recipe.draft ? ["^S  save it in Logseq"] : ["^D  put it on a day"]).concat(["^O  open the page with…"])

                                PlacesKeyCap {
                                    required property string modelData

                                    pt: rootQookbookBody.st.keyCap
                                    shown: rootQookbookBody.showsKeys && rootQookbookBody.held === Qt.Key_Control
                                    text: modelData
                                }
                            }
                        }
                    }

                    Column {
                        id: facts

                        x: photo.width + 28
                        width: parent.width - x
                        spacing: 8

                        Caps {
                            width: parent.width
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            lineHeight: 0.92
                            font.pixelSize: 40
                            text: inner.recipe ? inner.recipe.title.toUpperCase() : ""
                        }
                        Repeater {
                            model: inner.recipe ? inner.recipe.lines : []

                            Small {
                                required property string modelData

                                width: facts.width
                                wrapMode: Text.Wrap
                                maximumLineCount: 2
                                font.pixelSize: 16
                                text: modelData
                            }
                        }
                        Small {
                            width: parent.width
                            visible: text.length > 0
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            font.pixelSize: 16
                            text: {
                                const story = rootQookbookBody.story;

                                if (!story)
                                    return "";
                                return ["★".repeat(story.stars), Meals.past(story, rootQookbookBody.today), story.note].filter(said => said.length > 0).join("  ·  ");
                            }
                        }
                        Rectangle {
                            width: Math.min(parent.width, nextTime.implicitWidth + 28)
                            height: 30
                            radius: 15
                            visible: nextTime.text.length > 0
                            color: Qt.alpha(rootQookbookBody.st.accentColor, 0.14)
                            border.color: rootQookbookBody.st.accentColor

                            Small {
                                id: nextTime

                                anchors.centerIn: parent
                                color: rootQookbookBody.st.accentColor
                                text: {
                                    const next = rootQookbookBody.story ? rootQookbookBody.story.next : null;

                                    return next ? "Planned: " + Meals.spoken(Meals.number(next.day), rootQookbookBody.today) + ", " + next.meal : "";
                                }
                            }
                        }
                        Small {
                            width: parent.width
                            visible: inner.recipe !== null && inner.recipe.draft
                            wrapMode: Text.Wrap
                            maximumLineCount: 7
                            color: rootQookbookBody.st.accentColor
                            text: inner.recipe && inner.recipe.draft ? ["Not in Logseq yet. Ctrl+S saves it, Ctrl+O opens it in Platen to change it first."].concat(inner.recipe.look).join("\n") : ""
                        }
                        Small {
                            width: parent.width
                            visible: text.length > 0
                            wrapMode: Text.Wrap
                            maximumLineCount: 4
                            color: rootQookbookBody.st.textColor
                            font.family: rootQookbookBody.st.machineFamily
                            font.pixelSize: 17
                            text: inner.recipe ? inner.recipe.mine.join("  ") : ""
                        }
                    }

                    Row {
                        id: aboveIngredients

                        y: Math.max(photo.height, facts.height) + 24
                        spacing: 14

                        Caps {
                            font.pixelSize: 22
                            text: "INGREDIENTS"
                        }
                        Small {
                            y: 4
                            color: rootQookbookBody.st.accentColor
                            text: inner.recipe ? "−  " + Amounts.label(inner.recipe, rootQookbookBody.factor) + "  +" : ""
                        }
                    }
                    QookbookIngredients {
                        id: ingredients

                        y: aboveIngredients.y + 36
                        width: photo.width
                        columnWidth: photo.width
                        st: rootQookbookBody.st
                        recipe: inner.recipe
                        factor: rootQookbookBody.factor
                    }

                    Row {
                        x: facts.x
                        y: aboveIngredients.y
                        spacing: 14

                        Caps {
                            font.pixelSize: 22
                            text: "STEPS"
                        }
                        Small {
                            y: 4
                            visible: rootQookbookBody.factor !== 1
                            color: rootQookbookBody.st.accentColor
                            text: "still say the amounts of the page"
                        }
                    }
                    QookbookSteps {
                        id: steps

                        x: facts.x
                        y: ingredients.y
                        width: facts.width
                        st: rootQookbookBody.st
                        recipe: inner.recipe
                        tipsToo: small.diagram === null
                    }

                    // Only to recognise it: Enter shows it to read.
                    Item {
                        id: small

                        readonly property var diagram: inner.recipe ? inner.recipe.diagram : null

                        y: ingredients.y + Math.max(ingredients.height, steps.height) + 22
                        width: parent.width
                        height: parent.height - y
                        visible: diagram !== null && height > 110

                        Rectangle {
                            width: parent.width
                            height: 1
                            color: rootQookbookBody.st.lineColor
                        }
                        QyDiagram {
                            x: (parent.width - width * scale) / 2
                            y: 16 + (parent.height - 16 - height * scale) / 2
                            transformOrigin: Item.TopLeft
                            scale: width > 0 ? Math.max(0.01, Math.min(1, parent.width / width, (parent.height - 16) / height)) : 1
                            st: rootQookbookBody.st
                            diagram: small.diagram || ({ title: "", nodes: [], edges: [], lanes: [] })
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: rootQookbookBody.take()
                        }
                    }
                }
            }

            Small {
                y: parent.height - 26
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                opacity: rootQookbookBody.entrance.shown(3)
                text: (rootQookbookBody.service.adding ? "Reading a recipe…  ·  " : "") + (rootQookbookBody.about ? "↑ ↓: how many stars  ·  Enter: keep it, and the recipe says it the next time  ·  Esc: say nothing"
                    : rootQookbookBody.adding ? "Enter: put it on the list, and then the next one  ·  Esc: that was all"
                    : rootQookbookBody.printerAt >= 0 ? "Enter: print it  ·  ← →: another printer  ·  Esc: do not print"
                    : rootQookbookBody.listing ? (rootQookbookBody.row && rootQookbookBody.row.home ? "Space: I need it this time  ·  H: not always at home" : rootQookbookBody.row && rootQookbookBody.row.own ? "Space: I have it  ·  Delete: take it off" : "Space: I have it  ·  H: always at home") + "  ·  A: something else  ·  ← →: for fewer or more days  ·  Ctrl+S: into Logseq  ·  Ctrl+C: copy  ·  Ctrl+P: print  ·  Esc"
                    : rootQookbookBody.talking ? "Enter: answer" + (rootQookbookBody.interview.talk && rootQookbookBody.interview.talk.turns.length > 1 ? ", with nothing: I do not know  ·  ↑: change the answer before" : "") + "  ·  Shift+Enter: new line  ·  Ctrl+Enter: write the recipe down  ·  Ctrl+N: another recipe  ·  Esc: later"
                    : rootQookbookBody.moving ? "Enter: move it here  ·  arrows: which day and meal  ·  Ctrl+← →: another week  ·  Esc: it stays where it was"
                    : rootQookbookBody.hand ? "Enter: cook it then  ·  L: eat what is left of it then  ·  arrows: which day and meal  ·  Ctrl+← →: another week  ·  + −: for more or fewer  ·  Esc"
                    : rootQookbookBody.choosing ? "Enter: put it there  ·  Shift+Enter: eat what is left of it then  ·  type, or arrows: which recipe  ·  + −: for more or fewer  ·  Esc: back to the week"
                    : rootQookbookBody.walking && !rootQookbookBody.meal ? "Enter: choose a recipe for this meal  ·  arrows: which day and meal  ·  Ctrl+← →: another week  ·  hold Ctrl or Alt to see the keys  ·  Esc"
                    : rootQookbookBody.walking ? "Enter: large  ·  A: another dish for this meal  ·  M: move it  ·  Space: cooked, or not  ·  1 to 5, N: how it was  ·  Delete: take it out  ·  hold Ctrl or Alt to see the keys  ·  Esc"
                    : "Enter: large, with a diagram  ·  " + (rootQookbookBody.current && rootQookbookBody.current.draft ? "Ctrl+S: save it in Logseq" : "Ctrl+D, or drag it: on which day") + "  ·  Ctrl+L: shopping list  ·  Ctrl+T: " + (rootQookbookBody.interview.title ? "go on with " + rootQookbookBody.interview.title : "tell a recipe") + "  ·  Tab: which recipes  ·  hold Ctrl or Alt to see the keys  ·  :  all commands  ·  Esc")
            }
        }

        Loader {
            id: sheet

            anchors.fill: parent
            active: rootQookbookBody.grown > 0 && rootQookbookBody.current !== null
            opacity: rootQookbookBody.grown
            sourceComponent: QookbookSheet {
                objectName: "sheet"
                st: rootQookbookBody.st
                recipe: rootQookbookBody.current
                factor: rootQookbookBody.factor
                presence: rootQookbookBody.grown
                covered: !rootQookbookBody.large || openWith.opened
            }
        }
    }

    // All keys come here, also when the recipe lies over the shelf.
    function press(event) {
        const isCtrl = (event.modifiers & Qt.ControlModifier) !== 0;
        const isEnter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter;

        const isAlt = (event.modifiers & Qt.AltModifier) !== 0;

        if (event.key === Qt.Key_Control || event.key === Qt.Key_Alt)
            held = event.key;
        event.accepted = true;
        service.complaint = "";
        service.said = "";
        awaited = "";
        isIdle = false;
        if (event.key === Qt.Key_Escape && dragged)
            dragged = null;
        else if (isAlt)
            jump(event);
        else if (isCtrl && event.key >= Qt.Key_1 && event.key <= Qt.Key_9)
            reach(event.key - Qt.Key_1);
        else if (isCtrl && event.key === Qt.Key_T) {
            if (talking)
                aside = "";
            else
                toTalk();
        } else if (talking && !(isCtrl && [Qt.Key_F, Qt.Key_R, Qt.Key_W, Qt.Key_L, Qt.Key_Slash].includes(event.key)))
            pressInTalk(event, isCtrl, isEnter);
        else if (isCtrl && event.key === Qt.Key_F)
            search();
        else if (isCtrl && event.key === Qt.Key_R) {
            aside = "";
            large = !large && current !== null;
        }
        else if (event.key === Qt.Key_O && isCtrl)
            chooseOpener();
        else if (event.key === Qt.Key_S && isCtrl)
            save();
        // Not the one in https:// when somebody types a link.
        else if ((event.key === Qt.Key_Slash && isCtrl) || (event.text === ":" && !/^(https?|file)$/i.test(input.text.trim()) && !isSource))
            palette.open();
        else if (event.key === Qt.Key_L && isCtrl) {
            if (listing)
                aside = "";
            else
                toList();
        } else if (event.key === Qt.Key_P && isCtrl)
            askPrinter();
        else if (listing && !(isCtrl && [Qt.Key_W, Qt.Key_D, Qt.Key_Left, Qt.Key_Right].includes(event.key)))
            pressInList(event, isCtrl, isEnter);
        // A link has its own dashes.
        else if ((event.text === "+" || event.text === "-") && !isSource)
            more(event.text === "+" ? 1 : -1);
        else if (event.key === Qt.Key_D && isCtrl)
            carry();
        else if (event.key === Qt.Key_W && isCtrl) {
            if (choosing)
                chosen();
            else if (walking)
                leave();
            else
                walk(null);
        } else if (large) {
            if (event.key === Qt.Key_Escape || isEnter)
                large = false;
            else if (sheet.item)
                sheet.item.press(event);
        } else if (isCtrl && (event.key === Qt.Key_Left || event.key === Qt.Key_Right))
            week += event.key === Qt.Key_Left ? -7 : 7;
        else if (walking)
            pressInWeek(event, isEnter);
        else if (event.key === Qt.Key_Escape && choosing)
            chosen();
        else if (event.key === Qt.Key_Escape)
            closeRequested();
        else if (isEnter && choosing && event.modifiers & Qt.ShiftModifier)
            put(true);
        else if (isEnter)
            take();
        else if (event.key === Qt.Key_Right)
            select(selected + 1);
        else if (event.key === Qt.Key_Left)
            select(selected - 1);
        else if (event.key === Qt.Key_Down)
            climb(1);
        else if (event.key === Qt.Key_Up)
            climb(-1);
        else if (event.key === Qt.Key_PageDown)
            climb(3);
        else if (event.key === Qt.Key_PageUp)
            climb(-3);
        else if (event.key === Qt.Key_Tab)
            filterAt = (filterAt + 1) % filters.length;
        else if (event.key === Qt.Key_Backtab)
            turnOrder();
        else
            event.accepted = false;
    }

    // Alt leads to a place in the week: 1 to 7 are its days, B, L and D the meals.
    function jump(event) {
        const which = [Qt.Key_B, Qt.Key_L, Qt.Key_D].indexOf(event.key);

        if (event.key >= Qt.Key_1 && event.key <= Qt.Key_7)
            go(event.key - Qt.Key_1, mealAt);
        else if (which >= 0)
            go(dayAt, which);
    }

    // To a recipe on the shelf, from anywhere.
    function reach(place) {
        if (place >= results.length)
            return;
        large = false;
        aside = "";
        // Twice when a meal was on its way to another day.
        while (walking)
            leave();
        select(place);
    }

    function search() {
        aside = "";
        reach(selected);
        input.selectAll();
    }

    // Everything else is for the line you type in.
    function pressInTalk(event, isCtrl, isEnter) {
        if (event.key === Qt.Key_Escape)
            aside = "";
        else if (isEnter && isCtrl)
            finishTalk();
        else if (isEnter && !(event.modifiers & Qt.ShiftModifier)) {
            if (interview.hasAnswer)
                interview.answer();
            else
                service.complaint = "Type the name of the dish, or all you remember, then press Enter.";
        } else if (isCtrl && event.key === Qt.Key_N)
            newTalk();
        else if (isCtrl && event.key === Qt.Key_S)
            service.complaint = "What you said is kept already. Ctrl+Enter writes the recipe down, and then Ctrl+S saves that in Logseq.";
        else if (event.key === Qt.Key_Up && interview.typed.length === 0)
            interview.back();
        else if (event.key !== Qt.Key_Tab && event.key !== Qt.Key_Backtab)
            event.accepted = false;
    }

    // Neither from the shopping list.
    function pressInList(event, isCtrl, isEnter) {
        const isSide = event.key === Qt.Key_Left || event.key === Qt.Key_Right;
        const by = event.key === Qt.Key_Left ? -1 : 1;

        if (printerAt >= 0) {
            if (isSide)
                printerAt = (printerAt + by + service.printers.length) % service.printers.length;
            else if (isEnter)
                printList();
            else if (event.key === Qt.Key_Escape)
                printerAt = -1;
        } else if (event.key === Qt.Key_Escape)
            aside = "";
        else if (isCtrl && event.key === Qt.Key_C)
            copyList();
        else if (isCtrl)
            return;
        else if (isSide)
            lastDay = Math.max(Math.min(6, firstDay), Math.min(6, lastDay + by));
        else if (event.key === Qt.Key_A)
            adding = true;
        else if (!row)
            return;
        else if (event.key === Qt.Key_Down || event.key === Qt.Key_Up)
            rowAt = Math.max(0, Math.min(rows.length - 1, rowAt + (event.key === Qt.Key_Up ? -1 : 1)));
        else if (event.key === Qt.Key_PageDown || event.key === Qt.Key_PageUp)
            rowAt = Math.max(0, Math.min(rows.length - 1, rowAt + (event.key === Qt.Key_PageUp ? -10 : 10)));
        else if (event.key === Qt.Key_Space || isEnter)
            tickOff(rowAt);
        else if (event.key === Qt.Key_H)
            keepAtHome();
        else if (event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace)
            dropThing();
    }

    // Nothing goes to the search from here.
    function pressInWeek(event, isEnter) {
        if (event.key === Qt.Key_Escape)
            leave();
        else if (event.key === Qt.Key_Left || event.key === Qt.Key_Right)
            pace(event.key === Qt.Key_Left ? -1 : 1);
        else if (event.key === Qt.Key_Up || event.key === Qt.Key_Down)
            mealAt = Math.max(0, Math.min(2, mealAt + (event.key === Qt.Key_Up ? -1 : 1)));
        else if (hand) {
            if (isEnter || (event.key === Qt.Key_L && !moving))
                put(!isEnter);
        } else if (event.key === Qt.Key_A || (isEnter && !meal))
            choose();
        else if (!meal)
            return;
        else if (event.key === Qt.Key_M)
            pickUp();
        else if (event.key === Qt.Key_Tab)
            dishAt = (dishAt + 1) % dishes.length;
        else if (isEnter)
            large = recipeOf(meal) !== null;
        else if (event.key === Qt.Key_Space) {
            service.change([meal.done ? "uncooked" : "cooked", "--", meal.key]);
            if (!meal.done)
                ask(0);
        } else if (event.key === Qt.Key_N)
            ask(0);
        else if (event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace)
            service.change(["unplan", "--", meal.key]);
        else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_5) {
            service.change(["rate", "--stars", String(event.key - Qt.Key_0), "--", meal.key]);
            ask(event.key - Qt.Key_0);
        }
    }

    // Up and down keep the column; past the end is the last recipe.
    function climb(rows) {
        const to = selected + rows * perRow;

        if (to >= 0 && (to < results.length || Math.floor(selected / perRow) < Math.floor((results.length - 1) / perRow)))
            select(to);
        else if (to < 0)
            select(selected % perRow);
    }

    // The week has the keyboard, and the search does not blink.
    Item {
        id: hands

        Keys.onPressed: event => rootQookbookBody.press(event)
    }

    // What the mouse carries.
    QookbookPlate {
        x: rootQookbookBody.dragAt.x - width / 2
        y: rootQookbookBody.dragAt.y - height / 2
        width: 62
        visible: rootQookbookBody.dragged !== null
        opacity: rootQookbookBody.dropAt ? 1 : 0.7
        st: rootQookbookBody.st
        title: rootQookbookBody.dragged ? rootQookbookBody.dragged.title : ""
        cover: rootQookbookBody.dragged ? rootQookbookBody.dragged.cover : ""
    }

    PlatenPalette {
        id: palette

        objectName: "palette"
        anchors.fill: parent
        pt: rootQookbookBody.st.qreep.modules.platen
        commands: QookbookCommands {
            desk: rootQookbookBody
        }
        backdrop: page
        paneX: (width - paneWidth) / 2
        paneFoot: height - 56
        nothing: "No command has those words. Esc closes this."
        onChosen: command => {
            close();
            command.run();
        }
        onClosed: rootQookbookBody.home()
    }

    KipOpenWith {
        id: openWith

        property var recipe: null

        anchors.fill: parent
        kipTheme: rootQookbookBody.st.qreep.modules.kip
        iconFontFamily: rootQookbookBody.st.qreep.iconFontFamily
        first: [{ id: "platen", label: "Platen", hint: "on the paper, to change it", icon: "󰼭" }]
        onPicked: option => rootQookbookBody.openRequested(recipe, option)
    }
}
