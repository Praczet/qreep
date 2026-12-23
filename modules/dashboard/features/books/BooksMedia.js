.pragma library

const icons = {
    audio: String.fromCodePoint(0xf02cb),
    ebook: String.fromCodePoint(0xf04f6),
    book: String.fromCodePoint(0xf00ba),
    other: String.fromCodePoint(0xf00ba)
};

// How a book was read, from whatever the page calls it: audio, ebook, book or other.
function mediumOf(value) {
    const text = String(value || "").toLowerCase().replace(/[^a-z]/g, "");

    if (text.indexOf("audio") === 0)
        return "audio";
    if (text === "ebook" || text === "kindle" || text === "epub")
        return "ebook";
    if (["book", "paper", "physical", "print", "paperback", "hardcover"].indexOf(text) >= 0)
        return "book";
    return "other";
}
