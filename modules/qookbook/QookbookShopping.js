.pragma library
.import "QookbookAmounts.js" as Amounts
.import "QookbookMeals.js" as Meals

// What to buy for the planned meals: the ingredients of their recipes added up, in the order of a shop, and
// apart from it what is always at home. tools/qookbook/shopping.py keeps the list: { home: [names],
// lists: { "2027-01-02": [{ text, said, count, unit, name, done, own }] } }.

const OWN = "Also";
const HOME = "Probably at home";
const PIECES = ["", "big", "small", "medium", "large"];
// What is sold whole.
const WHOLE = PIECES.concat(["can", "tin", "pack", "bunch", "head", "ball"]);
const GRAMS = { mg: 0.001, g: 1, kg: 1000 };
const LITRES = { ml: 1, cl: 10, dl: 100, l: 1000, cup: 240 };
// In teaspoons, of 5 ml.
const SPOONS = { tsp: 1, tbsp: 3 };
// A tablespoon of it in grams, when somebody else wants it by weight.
const HEAVY = { "wheat flour": 8, "sugar": 12, "brown sugar": 12, "butter": 14, "salt": 18 };
// They say how it is, not what it is.
const LOOKS = ["fresh", "freshly", "ripe", "big", "small", "medium", "large", "salted", "unsalted", "organic", "of", "a", "the", "good", "optional"];
const SAME = {
    "black pepper": "pepper", "ground pepper": "pepper", "ground black pepper": "pepper", "table salt": "salt", "sea salt": "salt", "fine salt": "salt", "coarse salt": "salt",
    "white sugar": "sugar", "caster sugar": "sugar", "granulated sugar": "sugar", "flour": "wheat flour", "plain flour": "wheat flour", "all-purpose flour": "wheat flour",
    "plain wheat flour": "wheat flour", "frying oil": "oil", "vegetable oil": "oil", "cooking oil": "oil", "neutral oil": "oil", "extra virgin olive oil": "olive oil",
    "zucchini": "courgette", "eggplant": "aubergine", "cilantro": "coriander", "scallion": "spring onion", "ground beef": "beef mince", "minced beef": "beef mince",
    "bell pepper": "pepper, sweet", "sweet pepper": "pepper, sweet", "allspice berry": "allspice", "sodium bicarbonate": "baking soda", "bicarbonate of soda": "baking soda"
};
// The first line that fits, so what one word would get wrong stands in front.
const AISLES = [
    ["Oil, spices and baking", "vinegar|oil|lard|salt|sugar|flour|starch|yeast|baking powder|baking soda|vanilla|cocoa|chocolate chip|paprika|nutmeg|cinnamon|cumin|turmeric|curry|oregano|allspice|bay leaf|clove|cardamom|saffron|chilli (powder|flake)|cayenne pepper|(garlic|onion) powder|dried (basil|thyme|rosemary|marjoram|dill|parsley|mint|herb)|marjoram|spice|seasoning|gelatine|icing|syrup|sesame seed|mustard seed|peppercorn"],
    ["Dry and tins", "stock|broth|bouillon|passata|tomato (puree|paste|sauce)|ketchup|mayonnaise|mustard|(soy|fish|oyster|worcestershire|hot) sauce|tinned|canned|sun-dried|coconut (milk|cream)|peanut butter|pasta|spaghetti|lasagne|macaroni|penne|tagliatelle|noodle|gnocchi|rice|couscous|bulgur|quinoa|oat|semolina|buckwheat|groat|barley|lentil|chickpea|kidney bean|white bean|black bean|split pea|nut|almond|walnut|hazelnut|cashew|pistachio|peanut|raisin|sultana|prune|seed|honey|jam|olive|caper|gherkin|sauerkraut|breadcrumb|cracker|biscuit|chocolate"],
    ["Dairy and eggs", "egg|milk|butter|cream|yoghurt|yogurt|cheese|mozzarella|parmesan|feta|ricotta|mascarpone|halloumi|gouda|cheddar|emmental|gruyere|quark|twarog|kefir|buttermilk|white sauce|tofu"],
    ["Meat and fish", "beef|pork|veal|lamb|chicken|turkey|duck|goose|rabbit|mince|steak|bacon|ham|prosciutto|pancetta|sausage|kielbasa|chorizo|salami|meat|fish|salmon|trout|cod|tuna|herring|mackerel|anchovy|shrimp|prawn|mussel|squid"],
    ["Drinks", "wine|beer|cider|rum|vodka|brandy|cognac|whisky|coffee|tea|orange juice|apple juice|sparkling water"],
    ["Bread", "bread|baguette|bun|roll|toast|tortilla|pita|brioche|croissant|puff pastry|filo"],
    ["Vegetables and fruit", "sweet|potato|tomato|onion|shallot|leek|garlic|ginger|carrot|beetroot|celery|celeriac|parsnip|parsley root|turnip|radish|cabbage|kale|spinach|chard|lettuce|salad|rocket|cucumber|courgette|aubergine|pumpkin|squash|broccoli|cauliflower|brussels sprout|asparagus|artichoke|fennel|mushroom|pea|bean|corn|(red|green|yellow|chilli) pepper|chilli|avocado|lemon|lime|orange|apple|pear|plum|peach|apricot|cherry|grape|banana|mango|pineapple|melon|berry|strawberry|raspberry|blueberry|cranberry|fig|date|rhubarb|parsley|basil|thyme|rosemary|sage|dill|chive|mint|coriander|tarragon|herb|sprout"]
];
const SHOP = ["Vegetables and fruit", "Meat and fish", "Dairy and eggs", "Bread", "Dry and tins", "Oil, spices and baking", "Drinks", "Other things"];
const MATCH = AISLES.map(aisle => [aisle[0], new RegExp("(^|[ -])(" + aisle[1] + ")($|[ ,-])")]);
// Nobody says two garlics.
const ALWAYS_ONE = /(garlic|ginger|celery|broccoli|cauliflower|spinach|lettuce|parsley|dill|mint|basil|thyme|rice|bread|butter|cheese|milk|flour|salt|cabbage)$/;

function one(word) {
    if (/^(leaves|loaves|halves)$/.test(word))
        return word.replace(/ves$/, "f");
    if (word.length < 4 || /(ss|us|is)$/.test(word))
        return word;
    return /ies$/.test(word) ? word.replace(/ies$/, "y") : /(o|ch|sh|x|ss)es$/.test(word) ? word.slice(0, -2) : word.replace(/s$/, "");
}

// What two recipes call the same thing: "Ripe tomatoes" and "tomato".
function key(name) {
    const words = String(name).toLowerCase().replace(/\(.*?\)/g, " ").replace(/[.,;:*"]/g, " ").split(/\s+/).filter(word => word.length > 0);
    const said = (words.some(word => !LOOKS.includes(word)) ? words.filter(word => !LOOKS.includes(word)) : words).map(one).join(" ");

    return SAME[said] || said;
}

// "egg" when you need three of them.
function many(name) {
    const last = name.split(" ").pop();

    if (/ (for|in|with|or|of|and|from) /.test(name) || one(last.toLowerCase()) !== last.toLowerCase() || ALWAYS_ONE.test(name.toLowerCase()))
        return name;
    if (/leaf$/.test(name))
        return name.replace(/f$/, "ves");
    return /[^aeiou]y$/.test(name) ? name.replace(/y$/, "ies") : name + (/(s|x|ch|sh|tomato|potato)$/.test(name) ? "es" : "s");
}

function aisle(name) {
    const wanted = key(name);

    // Alone it is the one you grind.
    if (wanted === "pepper")
        return "Oil, spices and baking";
    const found = MATCH.find(entry => entry[1].test(wanted));

    return found ? found[0] : "Other things";
}

// It comes out of the tap.
function isWater(name) {
    return /(^| )water$/.test(key(name)) && !/(sparkling|mineral|coconut|rose|blossom|tonic)/.test(key(name));
}

// "about 200 g" behind "1 big onion" is what it weighs.
function weight(note) {
    const found = /(?:^|\b)about (\d+(?:[.,]\d+)?) ?(kg|g)\b/.exec(note);

    return found ? Number(found[1].replace(",", ".")) * GRAMS[found[2]] : 0;
}

// { count, unit, grams } of an ingredient, or what it says when there is nothing to count.
function amount(entry, factor) {
    if (entry.count === null)
        return { said: entry.said };
    const bare = entry.unit.toLowerCase().replace(/^(level|heaped|heaping) /, "");

    return { said: factor === 1 && !entry.to && entry.count % 1 === 0 ? entry.said : "", count: (entry.to || entry.count) * factor, unit: Amounts.ONE[bare] || bare, grams: weight(entry.note) * factor };
}

function spoons(value) {
    return value >= 3 ? Amounts.count(value / 3) + " tbsp" : Amounts.count(value) + " tsp";
}

// All amounts of one thing as one: { said: "550 g", pieces: how many you can count, or 0 }.
function sum(amounts, name) {
    const counted = amounts.filter(entry => entry.count !== undefined);
    const pieces = counted.filter(entry => PIECES.includes(entry.unit));
    const has = units => counted.some(entry => units[entry.unit]);
    // Two onions and 350 g of them: then the two are weighed as well, as heavy as the page says one is.
    const known = pieces.filter(entry => entry.grams > 0);
    const each = known.reduce((sum, entry) => sum + entry.grams, 0) / Math.max(1, known.reduce((sum, entry) => sum + entry.count, 0));
    const heavy = has(GRAMS) ? HEAVY[name] || 0 : 0;
    const totals = {};

    for (const entry of counted) {
        const add = (kind, value) => totals[kind] = (totals[kind] || 0) + value;

        if (GRAMS[entry.unit])
            add("g", entry.count * GRAMS[entry.unit]);
        else if (has(GRAMS) && each > 0 && PIECES.includes(entry.unit))
            add("g", entry.grams || entry.count * each);
        else if (heavy && SPOONS[entry.unit])
            add("g", entry.count * SPOONS[entry.unit] / 3 * heavy);
        else if (LITRES[entry.unit])
            add("ml", entry.count * LITRES[entry.unit]);
        else if (SPOONS[entry.unit])
            add(has(LITRES) ? "ml" : "tsp", entry.count * SPOONS[entry.unit] * (has(LITRES) ? 5 : 1));
        else
            add(PIECES.includes(entry.unit) ? "" : entry.unit, entry.count);
    }
    // Nobody buys a pinch more.
    if (Object.keys(totals).length > 1)
        delete totals.pinch;
    const sizes = pieces.map(entry => entry.unit).filter((unit, at, all) => all.indexOf(unit) === at);
    // 2.0000001 is two, not three.
    const whole = value => Math.ceil(Math.round(value * 100) / 100);
    const said = Object.keys(totals).map(kind => {
        const value = WHOLE.includes(kind) ? whole(totals[kind]) : totals[kind];

        if (kind === "")
            return String(value) + (sizes.length === 1 && sizes[0] ? " " + sizes[0] : "");
        return kind === "tsp" ? spoons(value) : Amounts.measure(value, kind).join(" ");
    });

    if (said.length === 0)
        return { said: amounts.map(entry => entry.said).find(words => words.length > 0) || "", pieces: 0, count: null, unit: "" };
    const kinds = Object.keys(totals);

    return { count: kinds.length === 1 ? totals[kinds[0]] : null, unit: kinds[0], said: amounts.length === 1 && amounts[0].said || said.join(" + "), pieces: whole(pieces.reduce((all, entry) => all + entry.count, 0)) };
}

// The meals from `first` to `last` that are still to be cooked. What is left over nobody buys again.
function meals(all, first, last) {
    return all.filter(meal => meal.cook && !meal.done && Meals.number(meal.day) >= first && Meals.number(meal.day) <= last);
}

// Is what you ticked off enough for what the plan wants now? Only the same kind of amount can be compared.
function covers(had, wanted) {
    const kinds = entry => entry.count === null ? null : [GRAMS, LITRES, SPOONS].reduce((all, units) => {
        const unit = amount(entry, 1).unit;

        return units[unit] ? [String(Object.keys(units)[0]), entry.count * units[unit]] : all;
    }, [PIECES.includes(amount(entry, 1).unit) ? "" : amount(entry, 1).unit, entry.count]);
    const first = kinds(had);
    const second = kinds(wanted);

    return first !== null && second !== null && first[0] === second[0] && first[1] >= second[1] * 0.999;
}

// { things: [{ key, name, said, text, aisle, dishes }], dishes, missing: dishes whose ingredients nobody knows }
function needed(planned, recipes) {
    const things = {};
    const dishes = [];
    const missing = [];

    for (const meal of planned) {
        const recipe = recipes.find(one => !one.draft && meal.page && one.page === meal.page);

        if (!recipe || recipe.ingredients.length === 0) {
            if (!missing.includes(meal.title))
                missing.push(meal.title);
            continue;
        }
        if (!dishes.includes(recipe.title))
            dishes.push(recipe.title);
        const factor = Amounts.factor(recipe, meal.amount);

        for (const entry of recipe.ingredients) {
            if (isWater(entry.name))
                continue;
            // "3 garlic cloves" is "3 cloves of garlic".
            const isClove = key(entry.name) === "garlic clove";
            const name = isClove ? "garlic" : entry.name;
            const own = things[key(name)] || (things[key(name)] = { key: key(name), name: name, aisle: aisle(name), amounts: [], dishes: [] });

            own.amounts.push(amount(isClove ? Object.assign({}, entry, { unit: "clove" }) : entry, factor));
            if (!own.dishes.includes(recipe.title))
                own.dishes.push(recipe.title);
        }
    }
    return {
        dishes: dishes,
        missing: missing,
        things: Object.keys(things).map(name => {
            const own = things[name];
            const all = sum(own.amounts, name);
            const shown = all.pieces > 1 ? many(own.name) : own.name;

            return { key: own.key, name: shown, said: all.said, count: all.count, unit: all.unit, text: text(all.said, shown), aisle: own.aisle, dishes: own.dishes };
        })
    };
}

// A question mark is not an amount.
function text(said, name) {
    return said && said !== "?" ? said + " " + name : name;
}

// Which names in the list of what is at home mean this, or null. Of "butter or oil" one is enough.
function atHome(name, home) {
    const ways = [name].concat(name.split(/ or /i)).map(key);
    const found = home.filter(own => ways.includes(key(own)));

    return found.length > 0 ? found : null;
}

// Everything the page shows, one row after the other: { aisle, key, name, said, text, dishes, done, own, home, before }.
// `saved` is the list as it is in Logseq, or null.
function rows(things, saved, home) {
    const old = (saved || []).filter(entry => !entry.own);
    const ready = things.map(thing => {
        const had = old.filter(entry => entry.done && key(entry.name) === thing.key);
        const done = had.some(entry => entry.text === thing.text || covers(entry, thing));

        // `before`: you bought some, and then the plan wanted more.
        return Object.assign({}, thing, { own: false, home: atHome(thing.name, home), done: done, before: done || had.length === 0 ? "" : had[0].text });
    });
    const mine = (saved || []).filter(entry => entry.own).map(entry => ({
        aisle: OWN, key: key(entry.name), name: entry.text, said: "", text: entry.text, dishes: [], done: entry.done, own: true, home: null, before: ""
    }));

    return SHOP.reduce((all, name) => all.concat(ready.filter(thing => !thing.home && thing.aisle === name)), [])
        .concat(mine, ready.filter(thing => thing.home).map(thing => Object.assign(thing, { aisle: HOME })));
}

// [[the part of the shop, its rows]], in the order of the rows.
function groups(list) {
    return list.reduce((all, row) => {
        if (all.length === 0 || all[all.length - 1][0] !== row.aisle)
            all.push([row.aisle, []]);
        all[all.length - 1][1].push(row);
        return all;
    }, []);
}

// What goes to Logseq, [text, is it ticked off]. Your own things are there already, and what is at home is not bought.
function toSave(list) {
    return groups(list.filter(row => !row.own && !row.home)).map(group => [group[0], group[1].map(row => [row.text, row.done])]);
}

function isSaved(list, saved) {
    const there = (saved || []).filter(entry => !entry.own).map(entry => entry.text).sort().join("\n");

    return saved !== null && there === list.filter(row => !row.own && !row.home).map(row => row.text).sort().join("\n");
}

// What is still to be bought, as words: for the clipboard and for the phone.
function words(title, list) {
    const open = list.filter(row => !row.done && !row.home);

    return open.length === 0 ? "" : [title].concat(groups(open).map(group => "\n" + group[0] + "\n" + group[1].map(row => "- " + row.text).join("\n"))).join("\n");
}

// And for the sheet of paper, see shopping_paper.py.
function sheet(title, dishes, list) {
    return {
        title: title,
        dishes: dishes.join(", "),
        groups: groups(list.filter(row => !row.done && !row.home)).map(group => [group[0], group[1].map(row => ({ said: row.said === "?" ? "" : row.said, name: row.name }))]),
        home: list.filter(row => row.home).map(said)
    };
}

// "salt (1 tsp)"
function said(row) {
    return row.name + (row.said && row.said !== "?" ? " (" + row.said + ")" : "");
}
