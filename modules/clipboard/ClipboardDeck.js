.pragma library

// Where each card of the clipboard deck sits, and how old an entry reads. No QML,
// no theme object, so tests/tst_clipboard_deck.qml can load it.
//
// The deck is a fan along the bottom of the screen: the selected card big and
// lifted, its neighbours a little smaller, tilted and sunk, overlapping more the
// further they are. It slides so the selected card stays near `focus`, but never
// leaves a gap on the left, and a short deck sits in the middle.

// [{ x, y, scale, rotation, opacity, z, distance }] for `count` cards. x is the card's
// centre; y how far it sinks below the selected one.
// o: { width, cardWidth, margin, focus (0..1 of width), shrink, minScale, overlap,
//      gap, sink, maxSink, tilt, maxTilt, fadeFrom, fadeTo }
function layout(count, selected, o) {
    const cards = [];
    const centers = [];

    if (count <= 0)
        return cards;

    const chosen = Math.max(0, Math.min(count - 1, selected));
    const scaleAt = index => Math.max(o.minScale, 1 - o.shrink * Math.abs(index - chosen));

    // Centres relative to the selected card, walking out both ways.
    centers[chosen] = 0;
    for (let index = chosen + 1; index < count; index++)
        centers[index] = centers[index - 1] + step(index - 1, index);
    for (let index = chosen - 1; index >= 0; index--)
        centers[index] = centers[index + 1] - step(index, index + 1);

    function step(a, b) {
        const half = o.cardWidth / 2 * (scaleAt(a) + scaleAt(b));
        // Next to the selected card the cards stand apart; further out they overlap.
        const near = Math.abs(a - chosen) === 0 || Math.abs(b - chosen) === 0;

        return near ? half + o.gap : half * o.overlap;
    }

    const left = centers[0] - o.cardWidth * scaleAt(0) / 2;
    const right = centers[count - 1] + o.cardWidth * scaleAt(count - 1) / 2;
    const room = o.width - o.margin * 2;
    let shift;

    if (right - left <= room)
        shift = o.width / 2 - (left + right) / 2;
    else
        shift = Math.min(o.width * o.focus, o.margin - left);

    for (let index = 0; index < count; index++) {
        const offset = index - chosen;
        const distance = Math.abs(offset);
        const fade = distance <= o.fadeFrom ? 1 : Math.max(0, 1 - (distance - o.fadeFrom) / Math.max(1, o.fadeTo - o.fadeFrom));

        cards.push({
            x: centers[index] + shift,
            y: Math.min(o.maxSink, o.sink * distance * distance),
            scale: scaleAt(index),
            rotation: Math.sign(offset) * Math.min(o.maxTilt, o.tilt * distance),
            opacity: fade,
            z: 1000 - distance,
            distance: distance
        });
    }
    return cards;
}

// "just now", "12 min ago", "3 h ago", "yesterday", "4 days ago"; "" without a time.
function age(copiedAt, now) {
    if (!(copiedAt > 0))
        return "";

    const minutes = Math.floor((now - copiedAt) / 60000);

    if (minutes < 1)
        return "just now";
    if (minutes < 60)
        return minutes + " min ago";
    if (minutes < 24 * 60 && sameDay(copiedAt, now))
        return Math.floor(minutes / 60) + " h ago";
    if (daysBetween(copiedAt, now) === 1)
        return "yesterday";
    return Math.max(1, daysBetween(copiedAt, now)) + " days ago";
}

// The stretch of time an entry belongs to, for the marks under the deck:
// "pinned", "now" (last 10 minutes), "today", "yesterday", "this week", "earlier".
function stretch(entry, now) {
    if (entry.pinHash && entry.pinHash.length > 0)
        return "pinned";
    if (!(entry.copiedAt > 0))
        return "";
    if (now - entry.copiedAt < 10 * 60000)
        return "now";

    const days = daysBetween(entry.copiedAt, now);

    if (days === 0)
        return "today";
    if (days === 1)
        return "yesterday";
    if (days < 7)
        return "this week";
    return "earlier";
}

function sameDay(a, b) {
    return daysBetween(a, b) === 0;
}

// Calendar days from a to b, in local time.
function daysBetween(a, b) {
    const dayA = new Date(a);
    const dayB = new Date(b);

    dayA.setHours(0, 0, 0, 0);
    dayB.setHours(0, 0, 0, 0);
    return Math.round((dayB.getTime() - dayA.getTime()) / 86400000);
}

// "2026-12-22T16:05:25Z" from clipvault, in milliseconds; 0 when it does not read.
function parseTime(text) {
    const value = Date.parse(String(text || "").trim());

    return isNaN(value) ? 0 : value;
}
