.pragma library

// The water under KIP's picture: two slow swells plus the ripples of what you type.
// All in pixels and seconds. A positive height is up.

const LIFETIME = 3;

function swell(x, time, size, phase) {
    return size * (Math.sin(x / 118 + time * 0.75 + phase) + 0.55 * Math.sin(x / 61 - time * 0.55 + phase * 2.3));
}

// A drop is { x, born, strength }. Its ring runs outwards both ways and dies down.
function ripple(x, time, drop) {
    const age = time - drop.born;

    if (age <= 0 || age >= LIFETIME)
        return 0;

    const offset = Math.abs(x - drop.x) - age * 210;

    return drop.strength * Math.min(1, age * 9) * Math.exp(-age * 1.7) * Math.exp(-(offset * offset) / 2800) * Math.cos(offset / 15);
}

function height(x, time, size, phase, drops) {
    let sum = swell(x, time, size, phase);

    for (const drop of drops)
        sum += ripple(x, time, drop);
    return sum;
}

// Degrees something floating at x leans, never far enough to capsize.
function lean(x, time, size, phase, drops) {
    const rise = height(x + 9, time, size, phase, drops) - height(x - 9, time, size, phase, drops);

    return Math.max(-24, Math.min(24, -Math.atan2(rise, 18) * 180 / Math.PI));
}

function rippling(drops, time) {
    return drops.length > 0 && time - drops[drops.length - 1].born < LIFETIME;
}

// Adds a drop and forgets the finished ones; fast typing keeps only the newest.
function add(drops, drop, limit) {
    return drops.filter(old => drop.born - old.born < LIFETIME).concat([drop]).slice(-limit);
}
