.pragma library

// The drop KIP opens from: the screen edge sags into a well, a drop hangs from it on a
// thinning neck, the neck snaps, and the drop becomes the card. Outlines are lists of
// { x, y }, top left of the owner at 0, 0.

// Steepness of a well: flat where it leaves the edge, pointed at its tip.
const STEEP = 3.6;

// How tall a teardrop's shoulders are above its middle, in radii.
const TAPER = 2.7;

// How far a well of this depth and half width reaches down at distance x from its middle.
function well(x, depth, reach, steep = STEEP) {
    const near = 1 - Math.abs(x) / reach;

    return near > 0 ? depth * Math.pow(near, steep) : 0;
}

// Half the width of a hanging drop, `off` below its middle: a round belly, tapering to a
// point above.
function teardrop(off, radius) {
    if (off >= 0)
        return off < radius ? Math.sqrt(radius * radius - off * off) : 0;

    const t = -off / (radius * TAPER);

    return t < 1 ? radius * Math.pow(1 - t, 1.5) * (1 + 1.5 * t) : 0;
}

// Half the width of well, neck and drop together at height y, melted into each other.
function halfWidth(y, shape) {
    const funnel = y < shape.depth ? shape.reach * (1 - Math.pow(y / shape.depth, 1 / STEEP)) : 0;
    const neck = y < shape.dropY ? shape.neck : 0;
    const drop = shape.radius > 0 ? teardrop(y - shape.dropY, shape.radius) : 0;

    return Math.pow(funnel * funnel * funnel + neck * neck * neck + drop * drop * drop, 1 / 3);
}

// What hangs from the edge, centred on x: { depth, reach, neck, dropY, radius }.
// Leave radius and neck at 0 for the bare well.
function hanging(centre, shape) {
    const bottom = Math.max(shape.depth, shape.radius > 0 ? shape.dropY + shape.radius : 0);
    const left = [];
    const right = [];
    const steps = 72;

    if (bottom <= 0.5)
        return [];
    for (let i = 0; i <= steps; i++) {
        // Closer together at both ends, where the outline turns fastest.
        const y = bottom * (1 - Math.cos(i / steps * Math.PI)) / 2;
        const half = i === steps ? 0 : halfWidth(y, shape);

        left.push({ x: centre - half, y: y });
        right.unshift({ x: centre + half, y: y });
    }
    return left.concat(right.slice(1));
}

// The card's top edge from left to right: round corners and the torn tip in the middle.
// A lower steep makes the tip fuller, which turns a circle into a teardrop.
function topEdge(width, radius, tip, tipReach, steep = STEEP) {
    const points = [];
    const middle = width / 2;
    const reach = Math.max(1, Math.min(tipReach, middle));
    const add = (x, y) => points.push({ x: x, y: y - well(x - middle, tip, reach, steep) });

    for (let i = 0; i <= 16; i++) {
        const angle = i / 32 * Math.PI;

        add(radius * (1 - Math.cos(angle)), radius * (1 - Math.sin(angle)));
    }
    if (middle - reach > radius)
        add(middle - reach, 0);
    for (let i = 1; i < 40; i++) {
        const x = middle - reach + reach * 2 * i / 40;

        if (x > radius && x < width - radius)
            add(x, 0);
    }
    if (middle - reach > radius)
        add(middle + reach, 0);
    for (let i = 16; i >= 0; i--) {
        const angle = i / 32 * Math.PI;

        add(width - radius * (1 - Math.cos(angle)), radius * (1 - Math.sin(angle)));
    }
    return points;
}

function card(width, height, radius, tip, tipReach, steep = STEEP) {
    const points = topEdge(width, radius, tip, tipReach, steep);

    for (let i = 0; i <= 16; i++) {
        const angle = i / 32 * Math.PI;

        points.push({ x: width - radius * (1 - Math.cos(angle)), y: height - radius * (1 - Math.sin(angle)) });
    }
    for (let i = 16; i >= 0; i--) {
        const angle = i / 32 * Math.PI;

        points.push({ x: radius * (1 - Math.cos(angle)), y: height - radius * (1 - Math.sin(angle)) });
    }
    points.push(points[0]);
    return points;
}

// After the snap the well springs back until the edge is flat. t runs from 0 to 1.
function recoil(from, t) {
    return Math.max(0, from * Math.exp(-7 * t) * Math.cos(11 * t));
}
