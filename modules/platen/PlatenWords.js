.pragma library

// Text as the search sees it: no accents, no capitals, no punctuation (a star vanishes, so bold is found too), and a space on both
// sides, so " " + word finds the start of a word.
function fold(text) {
    return " " + String(text).normalize("NFD").replace(/[\u0300-\u036f'’*]/g, "").toLowerCase().replace(/ł/g, "l")
        .replace(/[^a-z0-9\u00c0-\u1fff\u2c00-\uffff]+/g, " ").trim() + " ";
}

// The line as rich text, with every word that starts like one of `words` in `color`.
function marked(text, words, color) {
    return String(text).split(/(\s+)/).map(part => {
        const safe = part.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");

        return words.some(word => fold(part).includes(" " + word)) ? "<font color=\"" + color + "\"><b>" + safe + "</b></font>" : safe;
    }).join("");
}
