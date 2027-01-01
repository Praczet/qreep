import QtQuick

// Finds the same words in two readings of one file. bymyheart cuts a file into sentences and
// bymymind into nodes, so a place travels between them as {heading, words}, not as a number.
//
// No Quickshell in here, so qmltestrunner can load it: tests/tst_same_place.qml.
QtObject {
    id: rootSamePlace

    // Without what the two show differently: bullets, numbers of a list, task marks, cell borders.
    function squash(words) {
        return words.replace(/^\s*(?:[•☐☒]|\d+[.)])\s+/, "").replace(/^(?:TODO|DOING|DONE|NOW|LATER|WAITING|WAIT|IN-PROGRESS|CANCELED|CANCELLED)\s+/, "").toLowerCase().replace(/[\s"'`“”‘’…•·|+=:.,;()\[\]_-]+/g, "");
    }

    // Which of `texts` has the beginning of `words`: looked for from `from` on, then before it.
    // `pieces`: a text may also be only the first piece of the words.
    function find(texts, words, from, pieces) {
        const wanted = squash(words);
        const plain = texts.map(squash);

        if (wanted.length === 0)
            return -1;
        // Less and less of it: a table or a wrapped line breaks the words somewhere.
        for (const size of [60, 28, 12]) {
            const key = wanted.slice(0, size);

            for (let step = 0; step < plain.length; step++) {
                const at = (from + step) % plain.length;

                if (plain[at].includes(key) || pieces && plain[at].length >= 4 && wanted.startsWith(plain[at]))
                    return at;
            }
        }
        return -1;
    }

    // Exactly this heading, or -1. `headings` has "" where there is none.
    function heading(headings, words) {
        const wanted = squash(words);

        return wanted.length > 0 ? headings.map(squash).indexOf(wanted) : -1;
    }
}
