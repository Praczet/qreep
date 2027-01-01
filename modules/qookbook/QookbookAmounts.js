.pragma library

// Amounts of a recipe for more or fewer people. tools/qookbook/recipe_shelf.py has read them:
// { count, to, unit, said }. Without a count ("a pinch", "?") nothing is counted.

const PARTS = [[0, ""], [1 / 8, "⅛"], [1 / 4, "¼"], [1 / 3, "⅓"], [1 / 2, "½"], [2 / 3, "⅔"], [3 / 4, "¾"], [1, ""]];
const MANY = { cup: "cups", clove: "cloves", sprig: "sprigs", slice: "slices", can: "cans", tin: "tins", pack: "packs", bunch: "bunches", handful: "handfuls", pinch: "pinches",
    stick: "sticks", stalk: "stalks", leaf: "leaves", piece: "pieces", ball: "balls", head: "heads" };
const ONE = Object.keys(MANY).reduce((all, one) => Object.assign(all, { [MANY[one]]: one }), {});
const FACTORS = [0.5, 1, 1.5, 2, 3, 4, 5, 6];

// 1.5 is "1½", and 0.02 is still something.
function count(value) {
    const whole = Math.floor(value);
    const part = PARTS.reduce((best, one) => Math.abs(one[0] - (value - whole)) < Math.abs(best[0] - (value - whole)) ? one : best);

    if (part[0] === 1)
        return String(whole + 1);
    return (whole || !part[1] ? whole || "⅛" : "") + part[1];
}

// Grams and millilitres: nobody weighs 333 g.
function weight(value) {
    return String(value >= 100 ? Math.round(value / 5) * 5 : value >= 10 ? Math.round(value) : Math.round(value * 10) / 10);
}

function measure(value, unit) {
    const small = { kg: "g", l: "ml" }[unit];
    const big = { g: "kg", ml: "l" }[unit];

    if (small && value < 1)
        return [weight(value * 1000), small];
    if (big && value >= 1000)
        return [String(Math.round(value / 10) / 100), big];
    if (small || big || ["mg", "cl", "dl"].includes(unit))
        return [small ? String(Math.round(value * 100) / 100) : weight(value), unit];
    return [count(value), value > 1 ? MANY[unit] || unit : ONE[unit] || unit];
}

function said(entry, factor) {
    if (entry.count === null || factor === 1)
        return entry.said;
    const last = measure((entry.to || entry.count) * factor, entry.unit);
    const first = entry.to ? measure(entry.count * factor, entry.unit) : null;

    return (first ? first[0] + (first[1] === last[1] ? "" : " " + first[1]) + "–" : "") + last.join(" ").trim();
}

// "about 270 g" is about the amount on the page, so it is not true for another one.
function note(entry, factor) {
    return factor !== 1 && /\d/.test(entry.note) ? "" : entry.note;
}

// How many it is for, or 0 when the page does not say. "4-6" counts from 4.
function people(recipe) {
    return parseInt(recipe.serves) || 0;
}

// One person more or fewer, or the next of the usual factors.
function step(recipe, factor, by) {
    const base = people(recipe);

    if (base > 0)
        return Math.max(1, Math.min(99, Math.round(base * factor) + by)) / base;
    return FACTORS[Math.max(0, Math.min(FACTORS.length - 1, FACTORS.indexOf(factor) + by))];
}

function label(recipe, factor) {
    const number = Math.round(people(recipe) * factor);

    if (number === 0)
        return count(factor) + "×";
    return factor === 1 ? "for " + recipe.serves : "for " + number;
}

// What a planned meal says, "for 6" or "1½×", as a factor again.
function factor(recipe, amount) {
    const persons = /^for (\d+)$/.exec(amount);
    const times = /^(\d*)(\D?)×$/.exec(amount);

    if (persons)
        return people(recipe) > 0 ? Number(persons[1]) / people(recipe) : 1;
    return times ? Number(times[1]) + PARTS.find(part => part[1] === times[2])[0] || 1 : 1;
}

function safe(text) {
    return String(text).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
}
