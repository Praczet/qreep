import QtQuick
import Quickshell
import Quickshell.Io
import "../../core" as Core

// Asks tools/bymyheart/bymyheart for the texts and their audio. The tool owns the files;
// this only remembers what is open and where you are in it.
QtObject {
    id: rootByMyHeartService

    readonly property string tool: Quickshell.shellDir + "/tools/bymyheart/bymyheart"

    // A page from this folder is a day.
    property string journal: ""

    property var texts: []
    property var accents: []
    property var text: null
    property int passage: 0
    // The step you came for from the map, until you turn the drum. `m` goes back to it.
    property int marked: -1
    property int stage: 0
    property string error: ""
    property bool adding: false

    // The lector at work: how many sentences are ready.
    readonly property bool speaking: speaker.running
    property int made: 0
    property int total: 0

    // {word, ipa, audio}; the pronunciation comes first, the audio a little later.
    property var word: null
    // {word, meaning: {pos, text} or null, settled}: a guess first, then the answer.
    property var meaning: null
    property var meaningJob: null

    readonly property Core.SamePlace same: Core.SamePlace {}

    onPassageChanged: marked = -1

    signal added
    signal sampleReady(string audio)
    signal wordReady(string audio)
    // A passage of a file got its audio.
    signal passageReady(int passage)

    // A Markdown file opened with `read`. Its voice lasts until Qreep restarts, and so do
    // the meanings of its words: none of it is written down.
    readonly property bool reading: text !== null && text.reading === true
    property string readingVoice: ""
    property var readingMeanings: ({})

    // One question at a time, in order.
    property var queue: []

    property Process asker: Process {
        property var job: null

        environment: ({ QREEP_JOURNAL: rootByMyHeartService.journal })
        stdinEnabled: true
        stdout: StdioCollector {
            id: answer
        }
        stderr: StdioCollector {
            id: complaint
        }
        onStarted: {
            if (job.input)
                write(job.input);
            stdinEnabled = false;
        }
        onExited: code => {
            const done = job;

            if (code === 0) {
                rootByMyHeartService.error = "";
                done.then(JSON.parse(answer.text));
            } else {
                rootByMyHeartService.error = complaint.text.trim() || "bymyheart stopped with exit " + code;
                if (done.failed)
                    done.failed();
            }
            Qt.callLater(rootByMyHeartService.next);
        }
    }

    property Process speaker: Process {
        property bool sample: false
        property string slug: ""
        property int passage: -1

        environment: ({ QREEP_JOURNAL: rootByMyHeartService.journal })
        stdout: SplitParser {
            onRead: line => {
                const step = JSON.parse(line);

                if (speaker.sample) {
                    if (step.done === step.total)
                        rootByMyHeartService.show(speaker.slug, () => rootByMyHeartService.sampleReady(rootByMyHeartService.text.passages[0][0].audio));
                    return;
                }
                rootByMyHeartService.made = step.done;
                rootByMyHeartService.total = step.total;
                if (step.audio && speaker.passage < 0)
                    rootByMyHeartService.show(speaker.slug, null);
            }
        }
        stderr: StdioCollector {
            id: speakerComplaint
        }
        onExited: code => {
            // 143 and 15: stopped on purpose, for another voice.
            if (code !== 0 && code !== 143 && code !== 15)
                rootByMyHeartService.error = speakerComplaint.text.trim() || "The lector stopped with exit " + code;
            if (code === 0 && speaker.passage >= 0) {
                const passage = speaker.passage;
                rootByMyHeartService.show(speaker.slug, () => rootByMyHeartService.passageReady(passage));
            }
            if (rootByMyHeartService.afterSpeaker) {
                const then = rootByMyHeartService.afterSpeaker;
                rootByMyHeartService.afterSpeaker = null;
                Qt.callLater(then);
            }
        }
    }
    property var afterSpeaker: null

    property Process wordAsker: Process {
        property string wanted: ""

        stdout: SplitParser {
            onRead: line => {
                const found = JSON.parse(line);

                if (!rootByMyHeartService.word || rootByMyHeartService.word.asked !== wordAsker.wanted)
                    return;
                rootByMyHeartService.word = Object.assign({ asked: wordAsker.wanted }, found);
                if (found.audio)
                    rootByMyHeartService.wordReady(found.audio);
            }
        }
        onExited: {
            // Another word was clicked meanwhile.
            if (rootByMyHeartService.word && rootByMyHeartService.word.asked !== wanted)
                Qt.callLater(rootByMyHeartService.startWord);
        }
    }

    property Process meaningAsker: Process {
        property var job: null

        stdout: SplitParser {
            onRead: line => {
                const found = JSON.parse(line);

                if (found.settled && meaningAsker.job.slug.startsWith("/"))
                    rootByMyHeartService.readingMeanings[meaningAsker.job.place + meaningAsker.job.sentence] = found;
                if (meaningAsker.job === rootByMyHeartService.meaningJob)
                    rootByMyHeartService.meaning = found;
            }
        }
        // Another word was clicked meanwhile.
        onExited: {
            if (rootByMyHeartService.meaningJob !== job)
                Qt.callLater(rootByMyHeartService.startMeaning);
        }
    }

    onWordChanged: {
        if (word !== null)
            return;
        meaning = null;
        meaningJob = null;
        if (meaningAsker.running)
            meaningAsker.signal(15);
    }

    function ask(args, then, input, failed) {
        queue = queue.concat([{ args: args, then: then, input: input || "", failed: failed }]);
        next();
    }

    function next() {
        if (asker.running || queue.length === 0)
            return;
        asker.job = queue[0];
        queue = queue.slice(1);
        asker.command = [tool].concat(asker.job.args);
        asker.stdinEnabled = true;
        asker.running = true;
    }

    function refresh() {
        ask(["list"], found => {
            texts = found.texts;
            accents = found.accents;
        });
    }

    function show(slug, then) {
        // Many sentences can finish before one answer: ask once for all of them.
        if (!then && queue.some(job => (job.args[0] === "show" || job.args[0] === "page") && job.args[1] === slug))
            return;
        ask(slug.startsWith("/") ? pageArgs(slug) : ["show", slug], found => {
            if (text && text.slug === slug)
                text = found;
            if (then)
                then();
        });
    }

    function open(slug) {
        // Coming back to the page you left open is not opening it again.
        const again = text && text.slug === slug;

        ask([again ? "show" : "open", slug], found => {
            if (!again) {
                passage = 0;
                stage = 0;
            }
            text = found;
        });
    }

    function pageArgs(path) {
        return ["page", path].concat(readingVoice.length > 0 ? ["--voice", readingVoice] : []);
    }

    // `then` runs when there is something to look at: the page, or why there is none.
    function read(path, then) {
        ask(pageArgs(path), found => {
            word = null;
            passage = 0;
            marked = -1;
            stage = 0;
            readingMeanings = {};
            text = found;
            then("");
        }, "", () => then(error));
    }

    // A place in a file, in words bymymind knows too: {heading, words}. See core/SamePlace.qml.
    // `step` in the passage in front, or -1: the marked one, else its beginning.
    function placeAt(step) {
        const steps = text.passages[passage];
        const from = step >= 0 ? step : Math.max(0, marked);

        if (steps[from].kind === "heading")
            return { heading: steps[from].text, words: [] };
        const before = text.passages.slice(0, passage).concat([steps.slice(0, from)]).reduce((all, some) => all.concat(some), []).filter(one => one.kind === "heading");

        return {
            heading: before.length > 0 ? before[before.length - 1].text : "",
            words: steps.slice(from).filter(one => one.kind !== "heading").map(one => one.text)
        };
    }

    // Brings that place to the front and marks it.
    function goToPlace(place) {
        if (!place)
            return;
        const steps = text.passages.reduce((all, passage, at) => all.concat(passage.map((step, index) => ({ passage: at, index: index, step: step }))), []);
        const section = same.heading(steps.map(one => one.step.kind === "heading" ? one.step.text : ""), place.heading);
        const words = place.words.length > 0 ? same.find(steps.map(one => one.step.text), place.words[0], Math.max(0, section), true) : -1;
        const found = steps[words >= 0 ? words : section];

        if (!found)
            return;
        passage = found.passage;
        marked = found.index;
    }

    function setLearned(learned) {
        ask(["learned", text.slug, learned ? "yes" : "no"], found => {
            if (text && text.slug === found.slug)
                text = found;
        });
    }

    function leave() {
        if (reading)
            stopSpeaking();
        text = null;
        word = null;
        refresh();
    }

    function add(title, author, accent, body) {
        ask(["add", "--title", title, "--author", author, "--accent", accent], found => {
            adding = false;
            added();
            refresh();
            open(found.slug);
        }, body);
    }

    // A new voice reads the first sentence, so you hear whom you picked.
    function setVoice(option, value) {
        if (reading) {
            whenQuiet(() => ask(["page", text.slug, option, value], found => {
                readingVoice = found.voice;
                text = found;
            }));
            return;
        }
        whenQuiet(() => ask(["set", text.slug, option, value], found => {
            text = found;
            startSpeaker(true);
        }));
    }

    function createAudio() {
        whenQuiet(() => {
            made = text.spoken;
            total = reading ? 0 : text.sentences;
            startSpeaker(false);
        });
    }

    function startSpeaker(sample) {
        speaker.sample = sample;
        speaker.slug = text.slug;
        speaker.passage = reading ? passage : -1;
        speaker.command = [tool, "speak", text.slug].concat(sample ? ["--sample"] : reading ? ["--passage", String(passage), "--voice", text.voice] : []);
        speaker.running = true;
    }

    function stopSpeaking() {
        if (speaker.running)
            speaker.signal(15);
    }

    function whenQuiet(then) {
        if (!speaker.running) {
            then();
            return;
        }
        afterSpeaker = then;
        speaker.signal(15);
    }

    function askWord(asked) {
        word = { asked: asked, word: asked, ipa: "", audio: "" };
        if (wordAsker.running)
            wordAsker.signal(15);
        else
            startWord();
    }

    // `place`: which word of the sentence, as the cues count them.
    function askMeaning(sentence, place) {
        meaning = reading ? readingMeanings[place + sentence] || null : null;
        if (meaning)
            return;
        meaningJob = { slug: text.slug, sentence: sentence, place: place };
        if (meaningAsker.running)
            meaningAsker.signal(15);
        else
            startMeaning();
    }

    function startMeaning() {
        if (!meaningJob || meaningAsker.running)
            return;
        meaningAsker.job = meaningJob;
        meaningAsker.command = [tool, "meaning", meaningJob.slug, String(meaningJob.place), "--voice", text ? text.voice : "", "--", meaningJob.sentence];
        meaningAsker.running = true;
    }

    function startWord() {
        if (!word || !text || wordAsker.running)
            return;
        wordAsker.wanted = word.asked;
        wordAsker.command = [tool, "word", text.slug].concat(reading ? ["--silent", "--voice", text.voice] : []).concat(["--", word.asked]);
        wordAsker.running = true;
    }
}
