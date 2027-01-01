import QtQuick
import "../../components"
import "../kip"
import "../platen"
import "../platen/PlatenWords.js" as Words
import "QookbookAmounts.js" as Amounts
import "QookbookMeals.js" as Meals

// The recipes on their shelves with the week of meals below, and the chosen one beside them in full: half
// and half. Type to search, Enter shows one over the whole page, Ctrl+D puts it on a day.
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
        hand = null;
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
        if (recipe && recipe.draft) {
            service.complaint = recipe.title + " is a draft, so Logseq has no page for it yet and it cannot be planned. Save it first: Ctrl+S.";
            return;
        }
        if (recipe) {
            const place = Meals.free(service.meals, week, today, recipe.meals);

            dayAt = place.day - week;
            mealAt = place.meal;
        } else if (today >= week && today < week + 7) {
            dayAt = today - week;
        }
        large = false;
        hand = recipe;
        walking = true;
    }

    function leave() {
        if (!hand)
            factor = 1;
        walking = false;
        hand = null;
    }

    // `left`: nobody cooks then, you eat what there is.
    function put(left) {
        const amount = left || factor === 1 ? [] : ["--amount", Amounts.label(hand, factor)];

        service.change(["plan", "--day", Meals.iso(week + dayAt), "--meal", Meals.MEALS[mealAt]].concat(amount, left ? ["--left"] : [], ["--", hand.title]));
        leave();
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
        input.forceActiveFocus();
    }

    // Past the end is the next week.
    function pace(days) {
        const to = week + dayAt + days;

        week = Meals.weekOf(to, st.weekStart);
        dayAt = to - week;
    }

    function pick(day, which) {
        const again = walking && dayAt === day && mealAt === which;

        if (about)
            hush();
        dayAt = day;
        mealAt = which;
        if (hand)
            put(false);
        else if (again && recipeOf(meal))
            large = true;
        else
            walking = true;
    }

    function take() {
        if (isSource) {
            addRequested(input.text.trim());
            input.text = "";
            isIdle = true;
        } else if (current) {
            large = true;
        }
    }

    function more(by) {
        if (current)
            factor = Amounts.step(current, factor, by);
    }

    function save() {
        if (current && current.draft)
            service.change(["save", "--", current.page]);
        else if (current)
            service.complaint = current.title + " is a page in Logseq already, so there is nothing to save.";
    }

    // Takes the recipe into the week, or puts it back.
    function carry() {
        if (hand)
            leave();
        else if (current)
            walk(current);
    }

    function show(filter) {
        filterAt = filter;
    }

    function turnOrder() {
        orderAt = (orderAt + 1) % orders.length;
    }

    function chooseOpener() {
        if (!current)
            return;
        if (current.draft) {
            openRequested(current, { id: "platen" });
            return;
        }
        openWith.recipe = current;
        openWith.path = current.path;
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

        y: rootQookbookBody.cardsY + offset + rootQookbookBody.entrance.rise(slot)
        width: rootQookbookBody.half
        height: rootQookbookBody.cardsHeight
        opacity: rootQookbookBody.entrance.shown(slot)
        radius: 28
        color: rootQookbookBody.st.cardColor
        border.color: rootQookbookBody.st.lineColor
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

                height: rootQookbookBody.cardsHeight - rootQookbookBody.st.weekHeight - 16

                Rectangle {
                    x: 30
                    y: 22
                    width: parent.width - 60
                    height: 38
                    radius: 19
                    color: rootQookbookBody.st.fieldColor
                    border.color: rootQookbookBody.st.accentColor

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
                            color: rootQookbookBody.st.faintColor
                            font: input.font
                            text: "Your recipes, or what is in the fridge"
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
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        if (cell.isSelected)
                                            rootQookbookBody.take();
                                        else
                                            rootQookbookBody.select(cell.place);
                                    }
                                }
                            }
                        }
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
                        : rootQookbookBody.service.recipes.length === 0 ? "No recipes yet. Paste one and press Enter: its link, the path of a PDF, or all of its text."
                        : rootQookbookBody.typed.length > 0 ? "No recipe has all of that. For a new one paste its link, the path of a PDF or its text, and press Enter."
                        : "No recipes here. Tab shows the others."
                }
            }

            Card {
                offset: shelves.height + 16
                height: rootQookbookBody.st.weekHeight

                QookbookWeek {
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
                    walking: rootQookbookBody.walking
                    dayAt: rootQookbookBody.dayAt
                    mealAt: rootQookbookBody.mealAt
                    dishAt: rootQookbookBody.dishAt
                    hand: rootQookbookBody.hand
                    about: rootQookbookBody.about
                    complaint: rootQookbookBody.service.complaint
                    onPicked: (day, meal) => rootQookbookBody.pick(day, meal)
                    onAnswered: (stars, note) => rootQookbookBody.answer(stars, note)
                    onDismissed: rootQookbookBody.hush()
                }
            }

            Card {
                id: side

                slot: 2
                x: rootQookbookBody.half + 28

                Item {
                    id: inner

                    readonly property var recipe: rootQookbookBody.current

                    anchors.fill: parent
                    anchors.margins: 30
                    visible: recipe !== null
                    clip: true

                    QookbookPhoto {
                        id: photo

                        width: Math.round(parent.width * 0.36)
                        height: Math.round(width * 0.68)
                        st: rootQookbookBody.st
                        recipe: inner.recipe
                        capsPixelSize: 38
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
                    : rootQookbookBody.hand ? "Enter: cook it then  ·  L: eat what is left of it then  ·  arrows: which day and meal  ·  Ctrl+← →: another week  ·  + −: for more or fewer  ·  Esc"
                    : rootQookbookBody.walking ? "Enter: the recipe, large  ·  Space: cooked, or not  ·  1 to 5, N: how it was  ·  Delete: take it out  ·  Ctrl+D: plan it again  ·  Ctrl+← →: another week  ·  Esc"
                    : "Enter: large, with a diagram  ·  " + (rootQookbookBody.current && rootQookbookBody.current.draft ? "Ctrl+S: save it in Logseq" : "Ctrl+D: on which day") + "  ·  Ctrl+W: the week  ·  + −: for more or fewer  ·  Tab: which recipes  ·  :  all commands  ·  Esc")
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

        event.accepted = true;
        service.complaint = "";
        awaited = "";
        isIdle = false;
        if (event.key === Qt.Key_O && isCtrl)
            chooseOpener();
        else if (event.key === Qt.Key_S && isCtrl)
            save();
        // Not the one in https:// when somebody types a link.
        else if ((event.key === Qt.Key_Slash && isCtrl) || (event.text === ":" && !/^(https?|file)$/i.test(input.text.trim()) && !isSource))
            palette.open();
        // A link has its own dashes.
        else if ((event.text === "+" || event.text === "-") && !isSource)
            more(event.text === "+" ? 1 : -1);
        else if (event.key === Qt.Key_D && isCtrl)
            carry();
        else if (event.key === Qt.Key_W && isCtrl) {
            if (walking)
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
        else if (event.key === Qt.Key_Escape)
            closeRequested();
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

    // Nothing goes to the search from here.
    function pressInWeek(event, isEnter) {
        if (event.key === Qt.Key_Escape)
            leave();
        else if (event.key === Qt.Key_Left || event.key === Qt.Key_Right)
            pace(event.key === Qt.Key_Left ? -1 : 1);
        else if (event.key === Qt.Key_Up || event.key === Qt.Key_Down)
            mealAt = Math.max(0, Math.min(2, mealAt + (event.key === Qt.Key_Up ? -1 : 1)));
        else if (hand) {
            if (isEnter || event.key === Qt.Key_L)
                put(!isEnter);
        } else if (!meal)
            return;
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
        onClosed: input.forceActiveFocus()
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
