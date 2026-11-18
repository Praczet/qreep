import QtQuick
import Quickshell
import Quickshell.Io

// Reads a hand-written fixture pack for now. The spelling comparison lives here
// only until the helper from docs/q-hablo.md exists; QML should not keep it.
QtObject {
    id: rootHabloService

    property string packPath: Quickshell.shellDir + "/fixtures/hablo/fr.json"
    property var pack: null
    // Set by Hablo.qml; the games only ever call say().
    property QtObject audio: null
    property string loadError: ""
    property int cardIndex: 0

    // Cards that passed scripts/q-hablo-inbox, after the hand-written ones.
    property var acceptedCards: []
    readonly property string acceptedPath: pack && pack.language ? Quickshell.env("HOME") + "/Data/qreep/q-hablo/data/accepted/" + pack.language + "/cards.json" : ""
    // Cards thrown away with the bad card key: { word, at } each. Their words are
    // never played again, and scripts/q-hablo-inbox keeps the model off them.
    property var thrown: []
    readonly property string thrownPath: pack && pack.language ? Quickshell.env("HOME") + "/Data/qreep/q-hablo/data/thrown/" + pack.language + ".json" : ""
    readonly property var thrownWords: thrown.map(entry => clean(entry.word))
    // The last word thrown, for a short note under the task.
    property string lastThrown: ""
    readonly property var cards: (pack && pack.cards ? pack.cards : []).concat(acceptedCards).filter(item => thrownWords.indexOf(clean(item.word)) < 0)
    readonly property var card: cards.length > 0 ? cards[cardIndex % cards.length] : null
    readonly property var accents: pack && pack.accents ? pack.accents : []
    readonly property string languageName: pack && pack.languageName ? pack.languageName : ""
    // Mox's general material plus whatever fits the scene on screen, kept to the
    // lines that make sense in this game. A remark without "games" fits all of them.
    function remarksFor(game) {
        const common = pack && pack.remarks ? pack.remarks : [];
        const scene = pack && pack.scenes ? pack.scenes[hangmanScene] : null;
        const all = common.concat(scene && scene.remarks ? scene.remarks : []);

        return all.filter(remark => !remark.games || remark.games.indexOf(game) >= 0);
    }
    // easy | normal | hard | extreme. Lives here so it survives closing the panel.
    // Auto follows each word's spelling dots. Anything else is your override for
    // this game until Qreep restarts; nothing here is saved.
    property string hangmanLevel: "auto"
    // easy | normal | hard.
    property string puzzleLevel: "auto"
    // What the Échelle asks the puzzle for. Its own, so the Puzzle tab keeps yours.
    property string ladderPuzzleLevel: "easy"

    // A word climbs one rung when its current step is answered exactly without
    // peeking, and drops one when it is lost. Replayed from the attempts log, so
    // the log stays the only record of how you are doing.
    readonly property var rungTasks: ["puzzle:easy", "puzzle:normal", "puzzle:hard", "hangman", "cover"]
    property var rungs: ({})
    // Knowing what a word means is a separate question from spelling it.
    readonly property var meaningTasks: ["definition:easy", "definition:normal", "definition:hard"]
    property var meaningRungs: ({})
    // word -> { at, last, streak } from the flashcards.
    property var reviews: ({})
    // word -> { attempts, exact, trouble: { piece: count }, history: newest first }.
    // For the Carnet; rebuilt from the log like everything else.
    property var wordStats: ({})
    // Only the spelling games say which piece went wrong. A wrong hangman guess is
    // a guess, not a spelling mistake.
    readonly property var troubleTasks: ["cover", "puzzle"]
    readonly property int historyLength: 8
    // { tasks: { game: { attempts, exact } }, kinds: { kind: count } } for the
    // Carnet's Bilan. Games by base name, flashcards as "cards".
    property var totals: ({ tasks: {}, kinds: {} })
    // Mistakes that say something about you. Hangman's wrong guesses are guesses.
    readonly property var countedKinds: ["accent", "wrong", "missing", "extra", "misplaced", "fake", "close", "unrelated"]
    // Answers per local day, as "YYYY-MM-DD" -> count. For the streak and the
    // Carnet's activity grid.
    property var playedDays: ({})
    // Sittings: answers less than sittingGapMinutes apart belong together. One
    // counts as a session with sittingMinAnswers answers, or any Lecture answer.
    // Mox's vitality reads sessions per day through Fovia's import.
    property var sittings: []
    readonly property int sittingGapMinutes: 30
    readonly property int sittingMinAnswers: 5
    // Days in a row, ending today, or yesterday if today has not been played yet.
    readonly property int streak: streakFrom(playedDays)
    // easy | normal | hard, or auto to follow each word's meaning track.
    property string definitionLevel: "auto"
    property bool rungsRequested: false
    // The Ladder tab skips words that have finished; the others do not care.
    property bool ladderActive: false

    signal rungsLoaded

    // One scene file each, in scenes/.
    readonly property var sceneIds: ["ufo", "gallows", "station", "door", "shark"]
    // random, or one of sceneIds to stay on it.
    property string sceneChoice: "random"
    // What is on screen for the current word.
    property string hangmanScene: "ufo"
    // One array of keys per row, with the accents as a last row.
    readonly property var keyboardRows: {
        const rows = pack && pack.keyboard ? pack.keyboard.map(row => Array.from(row)) : [];

        return accents.length > 0 ? rows.concat([accents]) : rows;
    }

    // Every answer, one row each, because history not recorded is history gone.
    // Written by the sqlite3 CLI, like KIP's launch log, until the helper exists.
    property string dbPath: Quickshell.env("HOME") + "/Data/qreep/q-hablo/data/hablo.db"
    property var logQueue: []

    // The real Mox, through Fovara's IPC. Assumed awake until a call fails; the
    // game shows the remark itself when nobody answers.
    property var moxCommand: ["quickshell", "-c", "fovara", "ipc", "call", "fovian", "say"]
    property int moxSayDurationMs: 4500
    property bool moxReachable: true
    property string moxPending: ""

    // Understanding: short stories from the pack, read and then told back, then
    // the ones scripts/q-hablo-inbox accepted, newest last.
    property var acceptedStories: []
    readonly property string acceptedStoriesPath: pack && pack.language ? Quickshell.env("HOME") + "/Data/qreep/q-hablo/data/accepted/" + pack.language + "/stories.json" : ""
    readonly property var stories: (pack && pack.stories ? pack.stories : []).concat(acceptedStories)
    property int storyIndex: 0
    readonly property var story: stories.length > 0 ? stories[storyIndex % stories.length] : null
    // One scoring run at a time, held here so switching tabs does not lose it.
    // Waiting is part of the game: go and do flashcards, come back for the result.
    property string scoreStoryId: ""
    property string scoreSummary: ""
    property var scoreResult: null
    property string scoreError: ""
    readonly property bool scoring: scoreProcess.running
    // Each story climbs its own levels: 0 story and English in view, answer in
    // either language; 1 story in view, answer in French; 2 from memory, in French.
    readonly property var understandTasks: ["understand:0", "understand:1", "understand:2"]
    property var storyRungs: ({})
    // auto, or 0 / 1 / 2 as your override until restart.
    property string understandLevel: "auto"
    property int scoreLevel: 0
    property var scoreCommand: [Quickshell.shellDir + "/scripts/q-hablo-score_v0.0.1"]

    // Process has no "could not start" signal, so a start that never arrives counts as one.
    property bool scoreStarting: false

    readonly property Timer scoreStartCheck: Timer {
        interval: 1000
        onTriggered: {
            if (rootHabloService.scoreStarting) {
                rootHabloService.scoreStarting = false;
                rootHabloService.scoreError = "the scoring script did not start: " + rootHabloService.scoreCommand[0];
            }
        }
    }

    readonly property Process scoreProcess: Process {
        onStarted: rootHabloService.scoreStarting = false

        stdout: StdioCollector {
            id: scoreStdout
        }
        stderr: StdioCollector {
            id: scoreStderr
        }

        onExited: exitCode => rootHabloService.finishScore(exitCode, scoreStdout.text, scoreStderr.text)
    }

    readonly property Process moxProcess: Process {
        onExited: exitCode => {
            rootHabloService.moxReachable = exitCode === 0;
            if (rootHabloService.moxPending.length > 0)
                Qt.callLater(rootHabloService.moxSay, rootHabloService.moxPending);
        }
    }

    readonly property Process logProcess: Process {
        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0)
                    console.warn("q-hablo log:", text.trim());
            }
        }

        onExited: Qt.callLater(rootHabloService.flushLog)
    }

    readonly property Process rungProcess: Process {
        stdout: StdioCollector {
            onStreamFinished: rootHabloService.parseRungs(text)
        }
    }

    readonly property FileView packFile: FileView {
        path: rootHabloService.packPath
        preload: true
        watchChanges: true
        printErrors: false

        onLoaded: rootHabloService.parsePack(text())
        onFileChanged: reload()
        onLoadFailed: rootHabloService.loadError = "Cannot read " + rootHabloService.packPath
    }

    readonly property FileView acceptedFile: FileView {
        path: rootHabloService.acceptedPath
        preload: true
        watchChanges: true
        printErrors: false

        onLoaded: rootHabloService.parseAccepted(text())
        onFileChanged: reload()
        onLoadFailed: rootHabloService.acceptedCards = []
    }

    readonly property FileView acceptedStoriesFile: FileView {
        path: rootHabloService.acceptedStoriesPath
        preload: true
        watchChanges: true
        printErrors: false

        onLoaded: rootHabloService.parseAcceptedStories(text())
        onFileChanged: reload()
        onLoadFailed: rootHabloService.acceptedStories = []
    }

    // A small summary for anyone outside the game, Mox first: did you play today,
    // and one word worth a reminder. Read-only for them; only Hablo writes it.
    property string statePath: Quickshell.env("HOME") + "/.cache/qreep/hablo/state.json"

    readonly property FileView stateFile: FileView {
        path: rootHabloService.statePath
        atomicWrites: true
        printErrors: false
    }

    // Answers come in bursts; one write after the burst is enough.
    readonly property Timer publishTimer: Timer {
        interval: 2000
        onTriggered: rootHabloService.publishState()
    }

    readonly property FileView thrownFile: FileView {
        path: rootHabloService.thrownPath
        preload: true
        watchChanges: true
        atomicWrites: true
        printErrors: false

        onLoaded: rootHabloService.parseThrown(text())
        onFileChanged: reload()
        onLoadFailed: rootHabloService.thrown = []
    }

    readonly property Timer thrownNoteTimer: Timer {
        interval: 4000
        onTriggered: rootHabloService.lastThrown = ""
    }

    // No file just means nothing has been thrown yet. Deleting a line brings the card back.
    function parseThrown(text) {
        try {
            const parsed = JSON.parse(text);

            thrown = Array.isArray(parsed) ? parsed.filter(entry => entry && typeof entry.word === "string") : [];
        } catch (error) {
            console.warn("q-hablo: unreadable thrown cards");
        }
    }

    // The bad card key. One card, gone for good; you are the only check on the French.
    function throwCard(word) {
        if (!word || thrownPath.length === 0 || thrownWords.indexOf(clean(word)) >= 0)
            return;

        thrown = thrown.concat([{ word: clean(word), at: new Date().toISOString() }]);
        thrownFile.setText(JSON.stringify(thrown, null, 2) + "\n");
        lastThrown = clean(word);
        thrownNoteTimer.restart();
    }

    // No file just means nothing has been accepted yet.
    function parseAccepted(text) {
        try {
            const parsed = JSON.parse(text);

            acceptedCards = Array.isArray(parsed) ? parsed : [];
        } catch (error) {
            console.warn("q-hablo: unreadable accepted cards");
        }
    }

    // No file just means no story has been generated yet.
    function parseAcceptedStories(text) {
        try {
            const parsed = JSON.parse(text);

            acceptedStories = Array.isArray(parsed) ? parsed.filter(story => story && typeof story.id === "string" && typeof story.text === "string") : [];
        } catch (error) {
            console.warn("q-hablo: unreadable accepted stories");
        }
    }

    function parsePack(text) {
        try {
            pack = JSON.parse(text);
            loadError = "";
            loadRungs();
        } catch (error) {
            loadError = "Bad JSON in " + packPath;
        }
    }

    // No database yet just means no history yet: empty output, every word at the bottom.
    function loadRungs() {
        if (rungsRequested)
            return;

        rungsRequested = true;
        rungProcess.command = ["sqlite3", "-readonly", "-json", dbPath, "SELECT at, task, word, typed, verdict, mistakes, peeked FROM attempts WHERE language = " + sqlText(pack.language || "") + " ORDER BY id"];
        rungProcess.running = true;
    }

    function parseRungs(text) {
        const spelling = {};
        const meaning = {};
        const told = {};
        const reviewed = {};
        const stats = {};
        const days = {};
        const sat = [];
        let sums = { tasks: {}, kinds: {} };

        try {
            (text.trim().length > 0 ? JSON.parse(text) : []).forEach(row => {
                const key = clean(row.word);

                spelling[key] = nextRung(spelling[key] || 0, row.task, row.verdict, row.peeked === 1, rungTasks);
                meaning[key] = nextRung(meaning[key] || 0, row.task, row.verdict, row.peeked === 1, meaningTasks);
                told[key] = nextRung(told[key] || 0, row.task, row.verdict, false, understandTasks);
                if (row.task === "flashcard")
                    reviewed[key] = reviewAfter(reviewed[key], row.verdict, row.at);
                stats[key] = statsAfter(stats[key], row);
                days[dayKey(row.at)] = (days[dayKey(row.at)] || 0) + 1;
                sums = totalsAfter(sums, row);
                sittingAfter(sat, row.at, row.task);
            });
        } catch (error) {
            console.warn("q-hablo ladder: unreadable history");
        }

        rungs = spelling;
        meaningRungs = meaning;
        storyRungs = told;
        reviews = reviewed;
        wordStats = stats;
        playedDays = days;
        sittings = sat;
        totals = sums;
        rungsLoaded();
        publishTimer.restart();
    }

    function nextRung(rung, task, verdict, peeked, tasks) {
        const step = tasks[rung];

        if (!step || (task !== step && task.indexOf(step + ":") !== 0))
            return rung;

        if (verdict === "exact")
            return peeked ? rung : rung + 1;

        return verdict === "lost" || verdict === "wrong" ? Math.max(0, rung - 1) : rung;
    }

    function statsAfter(previous, row) {
        const stats = previous ? {
            attempts: previous.attempts,
            exact: previous.exact,
            trouble: Object.assign({}, previous.trouble),
            history: previous.history
        } : { attempts: 0, exact: 0, trouble: {}, history: [] };
        let mistakes = row.mistakes;

        if (typeof mistakes === "string") {
            try {
                mistakes = JSON.parse(mistakes);
            } catch (error) {
                mistakes = [];
            }
        }

        stats.attempts++;
        if (row.verdict === "exact" || row.verdict === "known")
            stats.exact++;
        if (troubleTasks.indexOf(row.task.split(":")[0]) >= 0)
            (Array.isArray(mistakes) ? mistakes : []).forEach(mistake => {
                if (mistake && mistake.letter)
                    stats.trouble[mistake.letter] = (stats.trouble[mistake.letter] || 0) + 1;
            });
        stats.history = [{ at: row.at, task: row.task, typed: row.typed || "", verdict: row.verdict }].concat(stats.history).slice(0, historyLength);

        return stats;
    }

    function dayKey(at) {
        return Qt.formatDate(new Date(at), "yyyy-MM-dd");
    }

    function streakFrom(days) {
        const day = new Date();
        let count = 0;

        if (!days[dayKey(day.getTime())])
            day.setDate(day.getDate() - 1);

        while (days[dayKey(day.getTime())]) {
            count++;
            day.setDate(day.getDate() - 1);
        }

        return count;
    }

    // The longest run of played days ever, for the Carnet next to the current one.
    function longestStreak(days) {
        const keys = Object.keys(days).sort();
        let best = 0;
        let run = 0;
        let previous = null;

        keys.forEach(key => {
            const day = new Date(key + "T12:00:00");

            run = previous && Math.round((day - previous) / 86400000) === 1 ? run + 1 : 1;
            best = Math.max(best, run);
            previous = day;
        });

        return best;
    }

    function totalsAfter(previous, row) {
        const base = row.task.split(":")[0];
        const game = base === "flashcard" ? "cards" : base;
        const tasks = Object.assign({}, previous.tasks);
        const kinds = Object.assign({}, previous.kinds);
        const before = tasks[game] || { attempts: 0, exact: 0 };
        let mistakes = row.mistakes;

        if (typeof mistakes === "string") {
            try {
                mistakes = JSON.parse(mistakes);
            } catch (error) {
                mistakes = [];
            }
        }

        tasks[game] = {
            attempts: before.attempts + 1,
            exact: before.exact + (row.verdict === "exact" || row.verdict === "known" ? 1 : 0)
        };
        // The cover game marks a wrong letter "wrong" too; hangman's are guesses.
        if (base !== "hangman")
            (Array.isArray(mistakes) ? mistakes : []).forEach(mistake => {
                if (mistake && countedKinds.indexOf(mistake.kind) >= 0)
                    kinds[mistake.kind] = (kinds[mistake.kind] || 0) + 1;
            });

        return { tasks: tasks, kinds: kinds };
    }

    // The pieces that went wrong most often over every word, most often first.
    function troubleEverywhere(count) {
        const merged = {};

        Object.keys(wordStats).forEach(word => {
            const trouble = wordStats[word].trouble;

            Object.keys(trouble).forEach(piece => merged[piece] = (merged[piece] || 0) + trouble[piece]);
        });

        return Object.keys(merged).sort((left, right) => merged[right] - merged[left]).slice(0, count).map(piece => ({ piece: piece, count: merged[piece] }));
    }

    // One word a day worth bringing up: the most missed, one never played, or the
    // least played. Which kind rotates by day, so it is not always the same nag.
    function reminderWord() {
        const pool = cards.map(item => ({
                    card: item,
                    stats: statsOf(item.word)
                }));
        const missed = pool.filter(entry => entry.stats.attempts >= 2 && entry.stats.exact / entry.stats.attempts < 0.6).sort((left, right) => left.stats.exact / left.stats.attempts - right.stats.exact / right.stats.attempts);
        const never = pool.filter(entry => entry.stats.attempts === 0);
        const least = pool.filter(entry => entry.stats.attempts > 0).sort((left, right) => left.stats.attempts - right.stats.attempts);
        const kinds = [
            { reason: "most-missed", list: missed },
            { reason: "never-played", list: never },
            { reason: "least-played", list: least }
        ].filter(kind => kind.list.length > 0);

        if (kinds.length === 0)
            return null;

        const now = new Date();
        const day = Math.floor((now - new Date(now.getFullYear(), 0, 0)) / 86400000);
        const kind = kinds[day % kinds.length];
        // Same word all day: the day picks it too, among the first few.
        const entry = kind.list[day % Math.min(kind.list.length, 3)];

        return {
            word: entry.card.word,
            pos: entry.card.pos || "",
            pronunciation: entry.card.pronunciation || "",
            definition: entry.card.definition || "",
            english: entry.card.english || "",
            reason: kind.reason,
            attempts: entry.stats.attempts,
            exact: entry.stats.exact
        };
    }

    // Adds one answer to the sitting list, in place. Rows arrive in time order.
    function sittingAfter(list, at, task) {
        const last = list.length > 0 ? list[list.length - 1] : null;

        if (!last || at - last.lastAt > sittingGapMinutes * 60000)
            list.push({ day: dayKey(at), answers: 0, lecture: false, lastAt: at });

        const current = list[list.length - 1];

        current.answers++;
        current.lecture = current.lecture || task.indexOf("understand") === 0;
        current.lastAt = at;
    }

    // Sessions per day from the first day Hablo has, zero days included: inside
    // that range the log is the authority, so no session really means none.
    function sessionsByDay(fromDay) {
        const result = {};
        const first = sittings.length > 0 ? sittings[0].day : "";

        if (first.length === 0)
            return result;

        const day = new Date(Math.max(new Date(first + "T12:00:00").getTime(), new Date(fromDay + "T12:00:00").getTime()));
        const today = dayKey(Date.now());

        while (dayKey(day.getTime()) <= today) {
            result[dayKey(day.getTime())] = 0;
            day.setDate(day.getDate() + 1);
        }

        sittings.forEach(sitting => {
            if (result[sitting.day] !== undefined && (sitting.answers >= sittingMinAnswers || sitting.lecture))
                result[sitting.day]++;
        });

        return result;
    }

    // Short word lists for Mox's showHablo: random, most missed, never played, and
    // untouched for longest. Up to ten each, with what a card needs to show them.
    function wordLists() {
        const size = 10;
        const entry = item => {
            const stats = statsOf(item.word);
            const last = stats.history.length > 0 ? stats.history[0].at : 0;

            return {
                word: item.word,
                pos: item.pos || "",
                pronunciation: item.pronunciation || "",
                definition: item.definition || "",
                english: item.english || "",
                sentence: item.sentence || "",
                sentenceEnglish: item.sentenceEnglish || "",
                attempts: stats.attempts,
                exact: stats.exact,
                lastPlayed: last > 0 ? dayKey(last) : ""
            };
        };
        const all = cards.map(entry);
        const shuffled = all.slice();

        for (let index = shuffled.length - 1; index > 0; index--) {
            const other = Math.floor(Math.random() * (index + 1));
            const held = shuffled[index];

            shuffled[index] = shuffled[other];
            shuffled[other] = held;
        }

        return {
            random: shuffled.slice(0, size),
            wrong: all.filter(item => item.attempts >= 2 && item.exact / item.attempts < 0.6).sort((left, right) => left.exact / left.attempts - right.exact / right.attempts).slice(0, size),
            "new": all.filter(item => item.attempts === 0).slice(0, size),
            stale: all.filter(item => item.attempts > 0).sort((left, right) => left.lastPlayed.localeCompare(right.lastPlayed)).slice(0, size)
        };
    }

    function publishState() {
        if (!pack)
            return;

        const days = Object.keys(playedDays).sort();
        const last = days.length > 0 ? days[days.length - 1] : "";
        const today = dayKey(Date.now());
        // Answers per day for the last eighteen weeks, for the dashboard's grid.
        const recent = {};
        const cutoff = dayKey(Date.now() - 125 * 86400000);

        days.filter(day => day >= cutoff).forEach(day => recent[day] = playedDays[day]);

        stateFile.setText(JSON.stringify({
            schemaVersion: 1,
            generatedAt: new Date().toISOString(),
            language: pack.language || "",
            languageName: pack.languageName || "",
            today: today,
            answersToday: playedDays[today] || 0,
            lastPlayedDay: last,
            streak: streak,
            recentDays: recent,
            recentSessions: sessionsByDay(cutoff),
            sessionRule: { gapMinutes: sittingGapMinutes, minAnswers: sittingMinAnswers },
            reminderWord: reminderWord(),
            wordLists: wordLists()
        }, null, 2) + "\n");
    }

    function statsOf(word) {
        return wordStats[clean(word)] || { attempts: 0, exact: 0, trouble: {}, history: [] };
    }

    // The pieces that went wrong most often, most often first.
    function troubleOf(word, count) {
        const trouble = statsOf(word).trouble;

        return Object.keys(trouble).sort((left, right) => trouble[right] - trouble[left]).slice(0, count);
    }

    function rungOf(word) {
        return rungs[clean(word)] || 0;
    }

    function recordRung(entry) {
        const key = clean(entry.word);
        const spellingBefore = rungs[key] || 0;
        const meaningBefore = meaningRungs[key] || 0;
        const spelling = nextRung(spellingBefore, entry.task, entry.verdict, entry.peeked, rungTasks);
        const meaning = nextRung(meaningBefore, entry.task, entry.verdict, entry.peeked, meaningTasks);
        const move = (spelling - spellingBefore) || (meaning - meaningBefore);

        if (entry.task.indexOf("understand:") === 0) {
            const told = Object.assign({}, storyRungs);

            told[key] = nextRung(told[key] || 0, entry.task, entry.verdict, false, understandTasks);
            storyRungs = told;
        }

        if (entry.task === "flashcard") {
            const copy = Object.assign({}, reviews);

            copy[key] = reviewAfter(copy[key], entry.verdict, Date.now());
            reviews = copy;
        }

        if (move === 0)
            return;

        const updatedSpelling = Object.assign({}, rungs);
        const updatedMeaning = Object.assign({}, meaningRungs);

        updatedSpelling[key] = spelling;
        updatedMeaning[key] = meaning;
        rungs = updatedSpelling;
        meaningRungs = updatedMeaning;

        const lines = pack && pack.ladder ? pack.ladder[move > 0 ? "up" : "down"] : null;

        if (lines && lines.length > 0)
            moxSay(lines[Math.floor(Math.random() * lines.length)].text);
    }

    // Auto: a new word is easy, then normal and hard as it climbs the puzzles.
    function puzzleLevelFor(word) {
        if (ladderActive)
            return ladderPuzzleLevel;
        if (puzzleLevel !== "auto")
            return puzzleLevel;

        return ["easy", "normal", "hard"][Math.min(rungOf(word), 2)];
    }

    // Auto: easy until the word is through the puzzles, normal on the hangman
    // rung, hard after. Extreme is only ever chosen by hand.
    function hangmanLevelFor(word) {
        if (hangmanLevel !== "auto")
            return hangmanLevel;

        const rung = rungOf(word);

        return rung < 3 ? "easy" : rung === 3 ? "normal" : "hard";
    }

    function definitionLevelFor(word) {
        if (definitionLevel !== "auto")
            return definitionLevel;

        const step = meaningTasks[Math.min(meaningRungs[clean(word)] || 0, meaningTasks.length - 1)];

        return step.slice(step.indexOf(":") + 1);
    }

    function reviewAfter(previous, verdict, at) {
        return {
            at: at,
            last: verdict,
            streak: verdict === "known" ? (previous ? previous.streak : 0) + 1 : 0
        };
    }

    // Known: 1, 2, 4, 8 days. Not yet: tomorrow. Totally not yet: already due.
    function nextDue(word) {
        const review = reviews[clean(word)];

        if (!review)
            return 0;

        const days = review.last === "known" ? Math.pow(2, review.streak - 1) : review.last === "notyet" ? 1 : 0;

        return review.at + days * 86400000;
    }

    // What the line above the board says. The last try belongs to the victim;
    // Mox gets everything before it.
    function remarkLine(game, english) {
        const words = game.lives <= 1 && game.verdict !== "won" ? lastWords(hangmanScene) : null;

        if (words)
            return (english ? words.speakerEn : words.speaker) + " : " + (english ? words.en : words.text);

        // Mox says it in the real bubble; the panel keeps only the English peek.
        if (!game.remark || (moxReachable && !english))
            return "";

        return "Mox : " + (english ? game.remark.en : game.remark.text);
    }

    // A function, not a binding: a round can start from the card's change signal,
    // before a binding on the same pack has caught up.
    function puzzleRules() {
        return pack && pack.puzzle ? pack.puzzle : {};
    }

    function ui(language, key) {
        const strings = pack && pack.ui ? pack.ui[language] : null;

        return strings && strings[key] ? strings[key] : key;
    }

    // Fovara's bubble takes 120 characters. A newer remark replaces a waiting one.
    function moxSay(text) {
        if (moxProcess.running) {
            moxPending = text;
            return;
        }

        moxPending = "";
        moxProcess.command = moxCommand.concat([text.slice(0, 120), String(moxSayDurationMs)]);
        moxProcess.running = true;
    }

    function sqlText(value) {
        return "'" + String(value).replace(/'/g, "''") + "'";
    }

    function logAttempt(entry) {
        const values = [Date.now(), sqlText(pack && pack.language ? pack.language : ""), sqlText(entry.task), sqlText(entry.word), sqlText(entry.typed), sqlText(entry.verdict), sqlText(JSON.stringify(entry.mistakes)), entry.peeked ? 1 : 0, Math.round(entry.durationMs)];
        const sql = "CREATE TABLE IF NOT EXISTS attempts (id INTEGER PRIMARY KEY, at INTEGER NOT NULL, language TEXT NOT NULL, task TEXT NOT NULL, word TEXT NOT NULL, typed TEXT NOT NULL, verdict TEXT NOT NULL, mistakes TEXT NOT NULL, peeked INTEGER NOT NULL, duration_ms INTEGER NOT NULL);" + "INSERT INTO attempts (at, language, task, word, typed, verdict, mistakes, peeked, duration_ms) VALUES (" + values.join(", ") + ");";

        logQueue = logQueue.concat([sql]);
        flushLog();

        const stats = Object.assign({}, wordStats);

        stats[clean(entry.word)] = statsAfter(stats[clean(entry.word)], {
            at: Date.now(),
            task: entry.task,
            typed: entry.typed,
            verdict: entry.verdict,
            mistakes: entry.mistakes
        });
        wordStats = stats;

        const sat = sittings.slice();

        if (sat.length > 0)
            sat[sat.length - 1] = Object.assign({}, sat[sat.length - 1]);
        sittingAfter(sat, Date.now(), entry.task);
        sittings = sat;
        totals = totalsAfter(totals, {
            task: entry.task,
            verdict: entry.verdict,
            mistakes: entry.mistakes
        });

        const days = Object.assign({}, playedDays);

        days[dayKey(Date.now())] = (days[dayKey(Date.now())] || 0) + 1;
        playedDays = days;
        recordRung(entry);
        publishTimer.restart();
    }

    function flushLog() {
        if (logProcess.running || logQueue.length === 0)
            return;

        logProcess.command = ["sqlite3", "-cmd", ".timeout 2000", dbPath, logQueue[0]];
        logQueue = logQueue.slice(1);
        logProcess.running = true;
    }

    // Never the same scene twice running; that would feel less random than it is.
    function pickScene() {
        if (sceneChoice !== "random") {
            hangmanScene = sceneChoice;
            return;
        }

        const others = sceneIds.filter(id => id !== hangmanScene);

        hangmanScene = others[Math.floor(Math.random() * others.length)];
    }

    function lastWords(scene) {
        const scenes = pack && pack.scenes ? pack.scenes : {};

        return scenes[scene] && scenes[scene].lastWords ? scenes[scene].lastWords : null;
    }

    // tall reaches above the middle band, long hangs below it. The letters are
    // per language because not every alphabet shares the Latin silhouette.
    function letterShape(letter) {
        const shapes = pack && pack.shapes ? pack.shapes : {};
        const base = withoutAccent(letter);

        if (shapes.tall && shapes.tall.indexOf(base) >= 0)
            return "tall";

        return shapes.long && shapes.long.indexOf(base) >= 0 ? "long" : "normal";
    }

    function storyLevelFor(id) {
        if (understandLevel !== "auto")
            return Number(understandLevel);

        return Math.min(storyRungs[clean(id)] || 0, 2);
    }

    function scoreStory(summary, level) {
        if (!story || scoreProcess.running || summary.trim().length === 0)
            return;

        scoreLevel = level;
        scoreStoryId = story.id;
        scoreSummary = summary.trim();
        scoreResult = null;
        scoreError = "";
        scoreProcess.command = scoreCommand.concat(["--json", JSON.stringify({
                story: story,
                summary: scoreSummary
            })]);
        scoreStarting = true;
        scoreProcess.running = true;
        scoreStartCheck.restart();
    }

    function finishScore(exitCode, text, errorText) {
        if (exitCode !== 0) {
            scoreError = errorText.trim().replace(/^q-hablo-score: /, "") || "scoring failed";
            return;
        }

        try {
            scoreResult = JSON.parse(text);
        } catch (error) {
            scoreError = "unreadable result";
            return;
        }

        // Logged under the story's id and level. 75 % or more climbs a level, under
        // half drops one. From level 1 the answer must be French to climb: English
        // there still counts as understood, it just does not move you up.
        const score = scoreResult.score || 0;
        const french = scoreResult.language === "fr";
        let verdict = score >= 0.75 ? "exact" : score >= 0.5 ? "won" : "wrong";

        if (verdict === "exact" && scoreLevel >= 1 && !french)
            verdict = "won";

        logAttempt({
            task: "understand:" + scoreLevel,
            word: scoreStoryId,
            typed: scoreSummary,
            verdict: verdict,
            mistakes: (scoreResult.mistakes || []).map(mistake => ({ letter: mistake.wrong, kind: "grammar" })),
            peeked: false,
            durationMs: 0
        });
    }

    function nextStory() {
        if (scoreProcess.running)
            return;

        scoreStoryId = "";
        scoreSummary = "";
        scoreResult = null;
        scoreError = "";
        storyIndex = stories.length > 0 ? (storyIndex + 1) % stories.length : 0;
    }

    function next() {
        if (cards.length === 0)
            return;

        let index = (cardIndex + 1) % cards.length;

        for (let step = 0; ladderActive && step < cards.length && rungOf(cards[index].word) >= rungTasks.length; step++)
            index = (index + 1) % cards.length;

        cardIndex = index;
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
