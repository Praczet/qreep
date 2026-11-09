import QtQuick
import Quickshell
import Quickshell.Io

// Reads a hand-written fixture pack for now. The spelling comparison lives here
// only until the helper from docs/q-hablo.md exists; QML should not keep it.
QtObject {
    id: rootHabloService

    property string packPath: Quickshell.shellDir + "/fixtures/hablo/fr.json"
    property var pack: null
    property string loadError: ""
    property int cardIndex: 0

    readonly property var cards: pack && pack.cards ? pack.cards : []
    readonly property var card: cards.length > 0 ? cards[cardIndex % cards.length] : null
    readonly property var accents: pack && pack.accents ? pack.accents : []
    readonly property string languageName: pack && pack.languageName ? pack.languageName : ""

    readonly property FileView packFile: FileView {
        path: rootHabloService.packPath
        preload: true
        watchChanges: true
        printErrors: false

        onLoaded: rootHabloService.parsePack(text())
        onFileChanged: reload()
        onLoadFailed: rootHabloService.loadError = "Cannot read " + rootHabloService.packPath
    }

    function parsePack(text) {
        try {
            pack = JSON.parse(text);
            loadError = "";
        } catch (error) {
            loadError = "Bad JSON in " + packPath;
        }
    }

    function ui(language, key) {
        const strings = pack && pack.ui ? pack.ui[language] : null;

        return strings && strings[key] ? strings[key] : key;
    }

    function next() {
        if (cards.length > 0)
            cardIndex = (cardIndex + 1) % cards.length;
    }

    // Empty when the word is not in the sentence: better no clue than the answer.
    function gapped(sentence, word) {
        const needle = word.toLowerCase();
        const lower = sentence.toLowerCase();
        let found = lower.indexOf(needle);
        let result = "";
        let position = 0;

        if (needle.length === 0 || found < 0)
            return "";

        while (found >= 0) {
            result += sentence.slice(position, found) + "_____";
            position = found + needle.length;
            found = lower.indexOf(needle, position);
        }

        return result + sentence.slice(position);
    }

    function clean(text) {
        return text.trim().normalize("NFC").replace(/’/g, "'").toLowerCase();
    }

    function withoutAccent(letter) {
        return letter.normalize("NFD").replace(/[̀-ͯ]/g, "");
    }

    // Aligns the attempt with the word on base letters, so an accent slip is not
    // scored like a wrong letter. Each letter gets a state: ok, accent, wrong,
    // missing (word only) or extra (attempt only).
    function compare(typed, word) {
        const attempt = Array.from(clean(typed));
        const target = Array.from(clean(word));
        const attemptBase = attempt.map(withoutAccent);
        const targetBase = target.map(withoutAccent);
        const distance = [];

        for (let row = 0; row <= attempt.length; row++) {
            distance.push([row]);
            for (let column = 1; column <= target.length; column++) {
                if (row === 0) {
                    distance[0].push(column);
                    continue;
                }

                const substitution = distance[row - 1][column - 1] + (attemptBase[row - 1] === targetBase[column - 1] ? 0 : 1);

                distance[row].push(Math.min(substitution, distance[row - 1][column] + 1, distance[row][column - 1] + 1));
            }
        }

        const attemptCells = [];
        const targetCells = [];
        let row = attempt.length;
        let column = target.length;

        while (row > 0 || column > 0) {
            const diagonal = row > 0 && column > 0;

            if (diagonal && attemptBase[row - 1] === targetBase[column - 1] && distance[row][column] === distance[row - 1][column - 1]) {
                const state = attempt[row - 1] === target[column - 1] ? "ok" : "accent";

                attemptCells.unshift({ letter: attempt[row - 1], state: state });
                targetCells.unshift({ letter: target[column - 1], state: state });
                row--;
                column--;
            } else if (diagonal && distance[row][column] === distance[row - 1][column - 1] + 1) {
                attemptCells.unshift({ letter: attempt[row - 1], state: "wrong" });
                targetCells.unshift({ letter: target[column - 1], state: "wrong" });
                row--;
                column--;
            } else if (column > 0 && distance[row][column] === distance[row][column - 1] + 1) {
                targetCells.unshift({ letter: target[column - 1], state: "missing" });
                column--;
            } else {
                attemptCells.unshift({ letter: attempt[row - 1], state: "extra" });
                row--;
            }
        }

        let verdict = "exact";

        if (distance[attempt.length][target.length] > 0)
            verdict = "wrong";
        else if (targetCells.some(cell => cell.state === "accent"))
            verdict = "accent";

        return {
            verdict: verdict,
            attempt: attemptCells,
            target: targetCells
        };
    }
}
