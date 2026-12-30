import QtQuick

// Finding words on the map. The text of a node is small HTML, so the words are read, and
// marked, around its tags. Capitals and accents do not matter: "zolty" finds "Żółty".
//
// No Quickshell in here, so qmltestrunner can load it: tests/tst_bymymind_search.qml.
QtObject {
    id: rootByMyMindSearch

    readonly property var entities: ({ "&nbsp;": " ", "&amp;": "&", "&lt;": "<", "&gt;": ">", "&quot;": "\"", "&#x27;": "'" })

    // One letter in, one letter out, so places in the folded text are places in the real one.
    function fold(letter) {
        const plain = letter.toLowerCase().normalize("NFD").charAt(0);

        return plain === "ł" ? "l" : plain;
    }

    function foldAll(words) {
        return Array.from(words).map(fold).join("");
    }

    // [{html, letter}]; the letter is "" for a tag.
    function pieces(html) {
        return (html.match(/<[^>]*>|&#?\w+;|[\s\S]/g) || []).map(piece => {
            if (piece === "<br>")
                return { html: piece, letter: " " };
            if (piece.length > 1 && piece[0] === "<")
                return { html: piece, letter: "" };
            return { html: piece, letter: fold(entities[piece] || piece.charAt(0)) };
        });
    }

    function words(html) {
        return pieces(html).map(piece => piece.letter).join("");
    }

    // The same HTML with <m> around every match; a mark closes before a tag and opens after it.
    function mark(html, query) {
        const parts = pieces(html);
        const text = parts.map(piece => piece.letter).join("");
        const wanted = foldAll(query);
        const lit = [];

        if (wanted.length === 0)
            return html;
        for (let at = text.indexOf(wanted); at >= 0; at = text.indexOf(wanted, at + wanted.length)) {
            for (let letter = 0; letter < wanted.length; letter++)
                lit[at + letter] = true;
        }

        let out = "";
        let open = false;
        let place = 0;
        for (const part of parts) {
            const on = part.letter !== "" && lit[place] === true;
            if (on !== open)
                out += on ? "<m>" : "</m>";
            open = on;
            out += part.html;
            place += part.letter.length;
        }
        return out + (open ? "</m>" : "");
    }

    // {hits: ids in reading order, glow: 2 a hit, 1 on the way to one, below: hits under it}
    function find(nodes, library, query) {
        const wanted = foldAll(query);
        const found = { hits: [], glow: nodes.map(() => 0), below: nodes.map(() => 0) };

        if (wanted.trim().length === 0)
            return found;
        for (let id = 0; id < nodes.length; id++) {
            if (library[id].includes(wanted)) {
                found.hits.push(id);
                found.glow[id] = 2;
            }
        }
        for (const id of found.hits) {
            for (let above = nodes[id].parent; above >= 0; above = nodes[above].parent) {
                found.below[above] += 1;
                found.glow[above] = Math.max(1, found.glow[above]);
            }
        }
        return found;
    }

    // The first hit from where you are on, or from the top again. An index in `hits`.
    function nearest(hits, from) {
        return Math.max(0, hits.findIndex(id => id >= from));
    }
}
