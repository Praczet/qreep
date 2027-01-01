.pragma library

// The days of the planner, and what the page Meals says about a recipe. A day is a number here, so a
// week is 7 of them and no summer time gets in between. tools/qookbook/meals.py has read the page:
// { key, done, cook, title, page, day: "2027-01-04", meal, amount, stars, note }, in the order of the days.

const MEALS = ["breakfast", "lunch", "dinner"];
// As Date counts them.
const WEEKDAYS = ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"];
const MONTHS = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];
const LENGTH = 86400000;

function ofDate(date) {
    return Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()) / LENGTH;
}

// NaN when it is not a day.
function number(iso) {
    return Date.parse(/^\d{4}-\d\d-\d\d$/.test(iso) ? iso + "T00:00:00Z" : "") / LENGTH;
}

function iso(day) {
    return new Date(day * LENGTH).toISOString().slice(0, 10);
}

function weekday(day) {
    return new Date(day * LENGTH).getUTCDay();
}

// The first day of its week, when weeks start on `first`.
function weekOf(day, first) {
    return day - (weekday(day) - first + 7) % 7;
}

// `mine` is any day of one week in which you cook; every second week from there is yours. Without it all are.
function isMine(start, mine, first) {
    const week = weekOf(number(mine), first);

    return isNaN(week) || (start - week) / 7 % 2 === 0;
}

// The week to plan: this one, or the next when this one is not yours.
function opening(today, mine, first) {
    const start = weekOf(today, first);

    return isMine(start, mine, first) ? start : start + 7;
}

function away(start, today, first) {
    const weeks = (start - weekOf(today, first)) / 7;

    return weeks === 0 ? "this week" : weeks === 1 ? "next week" : weeks === -1 ? "last week" : weeks > 0 ? "in " + weeks + " weeks" : -weeks + " weeks ago";
}

// "4 January", with the year when it is another one.
function date(day, today) {
    const at = new Date(day * LENGTH);
    const year = at.getUTCFullYear();

    return at.getUTCDate() + " " + MONTHS[at.getUTCMonth()] + (year === new Date(today * LENGTH).getUTCFullYear() ? "" : " " + year);
}

// "2 to 8 January", "30 January to 5 February".
function span(start, today) {
    return stretch(start, start + 6, today);
}

function stretch(from, to, today) {
    const first = date(from, today);
    const last = date(to, today);
    const same = first.replace(/^\d+ /, "") === last.replace(/^\d+ /, "");

    return from === to ? first : (same ? first.split(" ")[0] : first) + " to " + last;
}

function name(day) {
    const word = WEEKDAYS[weekday(day)];

    return word[0].toUpperCase() + word.slice(1);
}

// "Sat 2"
function short(day) {
    return name(day).slice(0, 3) + " " + new Date(day * LENGTH).getUTCDate();
}

function spoken(day, today) {
    return day === today ? "today" : day === today + 1 ? "tomorrow" : day === today - 1 ? "yesterday" : name(day) + " " + date(day, today);
}

function at(meals, day, meal) {
    const wanted = iso(day);

    return meals.filter(one => one.day === wanted && one.meal === MEALS[meal]);
}

// Where a recipe probably goes: the first free day from today on, for the last meal it is good for.
function free(meals, start, today, wanted) {
    const from = today >= start && today < start + 7 ? today : start;
    const good = MEALS.map((name, index) => index).filter(index => wanted.includes(MEALS[index])).reverse();
    const tried = good.length > 0 ? good : [2];

    for (const meal of tried) {
        for (let day = from; day < start + 7; day++) {
            if (at(meals, day, meal).length === 0)
                return { day: day, meal: meal };
        }
    }
    return { day: from, meal: tried[0] };
}

// { cooked: how often, last: the day, stars, note, next: the planned meal or null }
function history(meals, page, today) {
    const own = meals.filter(one => one.page === page);
    const done = own.filter(one => one.done);
    const cooked = done.filter(one => one.cook);
    const last = list => list[list.length - 1] || null;
    const rated = last(done.filter(one => one.stars > 0));
    const noted = last(done.filter(one => one.note.length > 0));

    return {
        cooked: cooked.length,
        last: cooked.length > 0 ? number(last(cooked).day) : 0,
        stars: rated ? rated.stars : 0,
        note: noted ? noted.note : "",
        next: own.find(one => !one.done && number(one.day) >= today) || null
    };
}

// "cooked 3 times, last on 12 December", or nothing.
function past(story, today) {
    if (story.cooked === 0)
        return "";
    const day = Math.abs(story.last - today) < 2 ? spoken(story.last, today) : "on " + date(story.last, today);

    return story.cooked === 1 ? "cooked once, " + day : "cooked " + (story.cooked === 2 ? "twice" : story.cooked + " times") + ", last " + day;
}

// "Beef goulash, 2×", "what is left of Beef goulash", with how it was.
function said(meal) {
    return (meal.cook ? meal.title : "what is left of " + meal.title) + (meal.amount ? ", " + meal.amount : "") + (meal.stars > 0 ? " " + "★".repeat(meal.stars) : "")
        + (meal.note ? " " + meal.note : "");
}
