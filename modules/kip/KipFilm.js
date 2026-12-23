.pragma library

// How KIP appears. One progress number (0 hidden, 1 open) becomes the position of every
// part, and played backwards the same film closes it. Every film ends in the same
// picture, so an open card can close with any of them.

const OPEN = ["honey", "drop", "unfold", "fade", "none"];
const CLOSE = ["honey", "oil", "fold", "fade", "none"];

function slice(progress, start, end) {
    return Math.max(0, Math.min(1, (progress - start) / (end - start)));
}

function ease(value) {
    return 1 - Math.pow(1 - value, 3);
}

// Goes a little past 1 and comes back.
function bloom(value) {
    const left = value - 1;

    return 1 + 2.1 * left * left * left + 1.1 * left * left;
}

// backdrop, surface, content: opacities of the dimmed desktop, the whole card, and what
//   is written on it.
// pull, fall, widen: the drop sagging off the edge, falling, and becoming a pill.
// slide: from above the screen edge (0) to its place (1); past 1 it swings lower.
// header, body: how far the card has opened above and below the input.
function at(film, progress, snapAt) {
    const still = { backdrop: 1, surface: 1, content: 1, pull: 1, fall: 1, widen: 1, slide: 1, header: 1, body: 1 };

    if (film === "honey") {
        return Object.assign(still, {
            backdrop: ease(slice(progress, 0, 0.4)),
            slide: bloom(progress),
            header: ease(slice(progress, 0.1, 1)),
            body: ease(slice(progress, 0.25, 1))
        });
    }
    if (film === "drop") {
        const unfold = slice(progress, snapAt + 0.2, 1);

        return Object.assign(still, {
            backdrop: ease(slice(progress, 0, 0.08)),
            // Waits until the card is wide enough to be written on.
            content: slice(progress, snapAt + 0.32, snapAt + 0.45),
            pull: slice(progress, 0, snapAt),
            fall: slice(progress, snapAt, snapAt + 0.16),
            widen: ease(slice(progress, snapAt + 0.12, snapAt + 0.38)),
            header: bloom(unfold),
            body: ease(unfold)
        });
    }
    if (film === "unfold") {
        return Object.assign(still, {
            backdrop: ease(slice(progress, 0, 0.5)),
            surface: slice(progress, 0, 0.3),
            header: bloom(progress),
            body: ease(progress)
        });
    }
    return Object.assign(still, { backdrop: ease(progress), surface: ease(progress) });
}

// The film a closing effect plays backwards. Oil is a shader, not a film.
function filmFor(closeEffect) {
    return closeEffect === "honey" ? "honey" : closeEffect === "fold" ? "unfold" : "fade";
}
