import QtQuick

// Everything on the screen, and what the keys mean. PlatenPanel only gives it a window.
//   Ctrl+Enter  file it in the journal and close
//   Esc         close; the text stays as a draft
//   Ctrl+J      to the journal page, and back to the note
//   Ctrl+Shift+J  puts this note's text on the journal page
//   Alt+PageUp, Alt+PageDown  older, newer note
//   F1          every key on one card; any other key puts it away
//   Ctrl+B      the book browser
//   Ctrl+/      the command palette, from anywhere in Platen
//   F2 lamp, F3 paper, F4 cursor marks, F7 template browser, F8 calendar language, F9 sound; the light: see knobs
Item {
    id: rootPlatenDesk

    required property QtObject pt
    required property QtObject service
    required property QtObject templates
    required property QtObject books
    required property QtObject library
    // PlatenSounds, or null for silence.
    property QtObject sounds: null
    property bool shown: true
    // key, modifier, setting, step, lowest, highest. What they change stays in settings.json.
    readonly property var knobs: [
        [Qt.Key_F5, Qt.NoModifier, "unlitBrightness", -5, 10, 100],
        [Qt.Key_F6, Qt.NoModifier, "unlitBrightness", 5, 10, 100],
        [Qt.Key_PageDown, Qt.ControlModifier, "litLines", -1, 0, 40],
        [Qt.Key_PageUp, Qt.ControlModifier, "litLines", 1, 0, 40],
        [Qt.Key_Left, Qt.AltModifier, "coneWidth", -10, 10, 160],
        [Qt.Key_Right, Qt.AltModifier, "coneWidth", 10, 10, 160],
        [Qt.Key_Down, Qt.AltModifier, "coneLength", -40, 80, 3000],
        [Qt.Key_Up, Qt.AltModifier, "coneLength", 40, 80, 3000]
    ]
    // The preview's extra keys. function(event): bool
    property var extraKeys: null
    property bool saving: false
    // From letting the old sheet down until the new one is in. The text on the paper and the
    // note in the service may belong to different notes then, so nothing is kept or saved.
    property bool changing: true
    property var arriving: null
    // Chosen in the browser while a sheet was still on its way.
    property string pendingPick: ""
    // Said when the next sheet is up.
    property string pendingMessage: ""
    readonly property alias view: view
    readonly property alias help: help
    readonly property alias browser: browser
    readonly property alias finder: finder
    readonly property alias shelf: shelf
    readonly property alias drafts: drafts
    readonly property alias palette: palette
    // Who had the keys before the palette.
    property Item lastFocus: null
    readonly property string message: note.text

    signal closeRequested
    signal interviewRequested(string page)
    // For a message that outlives the paper.
    signal announced(string title, string message)
    signal draftRequested(string id, string template)
    signal journalRequested
    signal moveRequested
    signal pageRequested(string page, string line)
    signal openRequested(var option, string path)
    signal newNoteRequested(string template)
    // older | newer
    signal stepRequested(string direction)

    opacity: shown ? 1 : 0

    Behavior on opacity {
        NumberAnimation {
            duration: rootPlatenDesk.pt.fadeDuration
        }
    }

    Component.onCompleted: {
        view.away = 1;
        view.editor.forceActiveFocus();
    }

    // The text when this sheet came up, or was last saved. Anything else is yours and not in
    // Logseq yet.
    property string settledText: ""

    // The sheet came up with text that is not in Logseq.
    property bool isDraft: false
    // An empty sheet, which is where the drafts are mentioned.
    property bool isFresh: false

    // The page in Logseq this sheet is, and the one it is an interview about. Often neither.
    property string pageName: ""
    property string interview: ""
    readonly property bool asking: books.busy && (books.job === "interview" || books.job === "compose")
    // The empty parts of this page are being looked up and written.
    readonly property bool filling: books.busy && books.job === "fill"
    // The question the machine is typing, and how much of it is on the paper.
    property string question: ""
    property int typedLetters: 0
    // The next sheet has a note that was just written for you: Esc saves it.
    property bool pendingUnsettled: false
    readonly property string mark: "» "

    // Everything on the paper goes along, so what you changed further up counts too.
    function answerQuestion() {
        if (asking || changing)
            return;
        typeAll();
        if (view.text.slice(view.text.lastIndexOf(mark)).split("\n").slice(1).join("").trim().length === 0) {
            say("Type your answer first. Or press Ctrl+Enter to write the note from what is here.", false);
            return;
        }
        keep();
        say("", false);
        books.talk("interview", interview, view.text);
    }

    function writeNote() {
        if (asking || changing)
            return;
        keep();
        say("", false);
        books.talk("compose", interview, view.text);
    }

    // Only what is empty, and only as a draft.
    function fillPage() {
        if (filling || saving || changing || !pageName)
            return;
        keep();
        say("", false);
        books.talk("fill", pageName, view.text);
    }

    // The rest of the question at once.
    function typeAll() {
        const rest = question.slice(typedLetters);

        question = "";
        typedLetters = 0;
        if (rest.length > 0)
            view.editor.insert(view.editor.length, rest);
    }

    Timer {
        interval: 22
        repeat: true
        running: rootPlatenDesk.question.length > 0
        onTriggered: {
            const desk = rootPlatenDesk;
            const letter = desk.question.charAt(desk.typedLetters);

            view.editor.insert(view.editor.length, letter);
            desk.typedLetters++;
            // Not for every letter: it types faster than anyone can hear.
            if (desk.typedLetters % 4 === 0 && desk.sounds)
                desk.sounds.play(desk.sounds.letterKey, 0.4);
            if (desk.typedLetters >= desk.question.length)
                desk.typeAll();
        }
    }

    Timer {
        id: askTimer

        property int seconds: 0

        interval: 1000
        repeat: true
        running: rootPlatenDesk.asking || rootPlatenDesk.filling
        onRunningChanged: seconds = 0
        onTriggered: seconds++
    }

    Connections {
        target: rootPlatenDesk.books

        function onAsked(answer) {
            if (!rootPlatenDesk.interview)
                return;
            const added = (view.text.endsWith("\n") ? "\n" : "\n\n") + answer.question + "\n";

            // Kept whole at once: the typing is only for show.
            rootPlatenDesk.service.keep(view.text + added);
            rootPlatenDesk.typedLetters = 0;
            rootPlatenDesk.question = added;
            if (answer.enough)
                rootPlatenDesk.say("That is enough for a note. Ctrl+Enter writes it, or answer one more.", false);
        }

        function onComposed(answer) {
            if (rootPlatenDesk.interview !== answer.page)
                return;
            rootPlatenDesk.pendingMessage = answer.message;
            rootPlatenDesk.pendingUnsettled = true;
            rootPlatenDesk.pageRequested(answer.page, "");
        }

        function onFilled(answer) {
            if (rootPlatenDesk.pageName !== answer.page)
                return;
            if (!answer.changed) {
                rootPlatenDesk.say(answer.message, false);
                return;
            }
            rootPlatenDesk.pendingMessage = answer.message;
            rootPlatenDesk.pendingUnsettled = true;
            rootPlatenDesk.pageRequested(answer.page, "");
        }

        function onFailed(job, message) {
            if (job === "fill")
                rootPlatenDesk.say(message, true);
            if (job === "interview" || job === "compose")
                rootPlatenDesk.say(message.replace(/[.\s]*$/, ". ") + "Your answers are kept. " + (job === "compose" ? "Ctrl+Enter" : "Enter") + " tries again.", true);
        }
    }

    // Every way of putting the paper away goes through here. What you typed is saved to Logseq
    // first; if that fails the sheet stays up and says why, and the next Esc keeps a draft.
    function close() {
        if (interview || saving || changing || view.text === settledText || view.text.trim().length === 0)
            dismiss();
        else
            save();
    }

    // Closes without saving, and says so when that leaves a draft.
    function dismiss() {
        typeAll();
        if (interview && isTalked())
            announced("Interview kept", "Ctrl+T on the book in your shelf goes on with it.");
        else if (!interview && !changing && !saving && view.text.trim().length > 0 && (isDraft || view.text !== settledText))
            announced("Kept as a draft", "Not in Logseq yet. Ctrl+D in Platen lists your drafts.");
        closeRequested();
    }

    // Anything of yours between the questions.
    function isTalked(): bool {
        return view.text.split("\n").some(line => line.trim().length > 0 && !line.startsWith(mark));
    }

    // Keeps the draft and lets the sheet down. arrive() brings the next one.
    function leave() {
        if (changing)
            return;
        keep();
        keepTimer.stop();
        changing = true;
        upAnimation.stop();
        downAnimation.start();
    }

    // Like leave(), but the sheet stays until there is another one.
    function hold() {
        keep();
        keepTimer.stop();
        changing = true;
    }

    function release() {
        changing = false;
        takeKeys();
    }

    function takeKeys() {
        if (!browser.shown && !finder.shown && !shelf.shown && !palette.shown && !drafts.shown)
            view.editor.forceActiveFocus();
    }

    // prepare() puts the new sheet in while nobody can see it.
    function arrive(prepare) {
        arriving = prepare;
        if (downAnimation.running)
            return;
        if (view.away < 1) {
            upAnimation.stop();
            downAnimation.start();
        } else {
            comeUp();
        }
    }

    function comeUp() {
        if (!arriving)
            return;
        view.away = 1;
        arriving();
        arriving = null;
        changing = false;
        // Only now: a text that can be edited again starts with the cursor at its end.
        if (service.landing.length > 0)
            view.goTo(service.landing);
        service.landing = "";
        upAnimation.restart();
        if (pendingPick.length > 0) {
            const name = pendingPick;

            pendingPick = "";
            pick(name);
        }
    }

    NumberAnimation {
        id: downAnimation

        target: view
        property: "away"
        to: 1
        duration: rootPlatenDesk.pt.sheetDownDuration
        easing.type: Easing.InCubic
        onFinished: rootPlatenDesk.comeUp()
    }

    NumberAnimation {
        id: upAnimation

        target: view
        property: "away"
        to: 0
        duration: rootPlatenDesk.pt.sheetUpDuration
        easing.type: Easing.OutCubic
    }

    function put(answer) {
        const parts = answer.date.split("-").map(Number);
        const template = templates.named(answer.template);

        // Another sheet: nobody waits for that answer any more.
        if (asking || filling)
            books.stop();
        question = "";
        saving = false;
        pageName = answer.page || "";
        interview = answer.interview || "";
        view.template = template;
        view.book = answer.book || null;
        view.day = new Date(parts[0], parts[1] - 1, parts[2]);
        // The same note always comes back on the same sheet.
        view.seed = Array.from(answer.id).reduce((sum, letter) => (sum * 31 + letter.charCodeAt(0)) % 8999, 7) / 100;
        view.load(answer.fresh ? String(template.text || "") : answer.text);
        // The template's own words are not a draft yet.
        service.keptText = view.text;
        // Text that was just moved here still has to be saved.
        settledText = answer.moved || pendingUnsettled ? "" : view.text;
        pendingUnsettled = false;
        isDraft = answer.dirty;
        isFresh = answer.fresh;
        if (isFresh)
            service.askDrafts("drafts", "");
        takeKeys();
        say(pendingMessage || answer.message, false);
        pendingMessage = "";
    }

    function keep() {
        typeAll();
        if (!changing)
            service.keep(view.text);
    }

    function save() {
        if (interview) {
            writeNote();
            return;
        }
        if (saving || changing || filling)
            return;
        saving = true;
        keepTimer.stop();
        service.save(view.text);
    }

    function say(text, isError) {
        note.text = text;
        note.isError = isError;
        note.opacity = text.length > 0 ? 1 : 0;
        // Long enough to read, errors until you type again or something else is said.
        noteTimer.stop();
        if (text.length > 0 && !isError) {
            noteTimer.interval = 1500 + text.length * 45;
            noteTimer.start();
        }
    }

    function set(name, value, words) {
        if (pt.qreep.config.set("platen." + name, value))
            say(words + ": " + (value === true ? "on" : value === false ? "off" : value), false);
        else
            say("Not changed: ~/.config/qreep/settings.json is not valid JSON. Fix that file, then press the key again.", true);
    }

    function after(value, choices): string {
        return choices[(choices.indexOf(value) + 1) % choices.length];
    }

    function togglePalette() {
        if (palette.shown) {
            palette.close();
            return;
        }
        help.shown = false;
        lastFocus = Window.activeFocusItem;
        palette.open();
    }

    function runCommand(command) {
        if (command.stays) {
            command.run();
            return;
        }
        if (command.needsSheet && (saving || changing)) {
            say("The sheet is still moving. Press Enter again in a moment.", false);
            return;
        }
        putAway();
        view.editor.forceActiveFocus();
        command.run();
    }

    // Everything that lies over the sheet.
    function putAway() {
        palette.shown = false;
        help.shown = false;
        browser.shown = false;
        shelf.shown = false;
        drafts.shown = false;
        if (finder.shown)
            finder.close();
    }

    // A look key, pressed by the palette.
    function press(key, modifiers) {
        look({ key: key, modifiers: modifiers || Qt.NoModifier });
    }

    // Keys that change how it looks.
    function look(event): bool {
        // The keypad flag is not a modifier anyone pressed.
        const modifiers = event.modifiers & ~Qt.KeypadModifier;
        const knob = knobs.find(entry => entry[0] === event.key && entry[1] === modifiers);

        if (knob) {
            const name = knob[2] === "unlitBrightness" && pt.isDark ? "darkBrightness" : knob[2];

            set(name, Math.max(knob[4], Math.min(knob[5], pt[name] + knob[3])), ({
                unlitBrightness: "Paper outside the light (%)",
                darkBrightness: "Dark paper outside the light (%)",
                litLines: "Lit lines",
                coneWidth: "Cone width (degrees)",
                coneLength: "Cone length (pixels)"
            })[name]);
            return true;
        }
        if (modifiers !== Qt.NoModifier)
            return false;
        switch (event.key) {
        case Qt.Key_F2:
            set("lamp", !pt.lampOn, "Lamp");
            return true;
        case Qt.Key_F3:
            set("paper", after(pt.paper, pt.papers), "Paper");
            return true;
        case Qt.Key_F4:
            nextMark();
            return true;
        case Qt.Key_F7:
            browse();
            return true;
        case Qt.Key_F8:
            set("calendarLanguage", after(pt.calendarLanguage, ["en", "pl", "fr"]), "Calendar language");
            return true;
        case Qt.Key_F9:
            nextSound();
            return true;
        }
        return false;
    }

    function nextSound() {
        const next = after(pt.sound, ["typewriter", "wayvibes", "off"]);

        set("sound", next, "Sound");
        if (next === "typewriter" && !note.isError && sounds && sounds.pack.length === 0)
            say("No typewriter to hear: put a sound pack of WAV files into ~/.wayvibes/keyboard. Until then you hear wayvibes as usual.", true);
    }

    // The next pack that Platen can play, heard at once.
    function nextPack() {
        if (!sounds || sounds.names.length === 0)
            return;
        set("soundPack", after(sounds.pack, sounds.names), "Typewriter");
        Qt.callLater(() => sounds.play(sounds.letterKey, 1));
    }

    function turnSound(step) {
        set("soundVolume", Math.max(0, Math.min(100, pt.soundVolume + step)), "Typewriter volume (%)");
        if (sounds)
            sounds.play(sounds.letterKey, 1);
    }

    // What shows where the next letter lands: both, only red, only metal, nothing.
    function nextMark() {
        const next = pt.caret && pt.guide ? [true, false] : pt.caret ? [false, true] : pt.guide ? [false, false] : [true, true];

        set("caret", next[0], "Red mark");
        set("guide", next[1], "Metal");
        if (!note.isError)
            say("Cursor: " + (next[0] && next[1] ? "red mark and metal" : next[0] ? "red mark" : next[1] ? "metal" : "nothing"), false);
    }

    function showShelf(query) {
        palette.shown = false;
        help.shown = false;
        browser.shown = false;
        drafts.shown = false;
        if (finder.shown)
            finder.close();
        shelf.open(query);
    }

    function findBook(query) {
        palette.shown = false;
        help.shown = false;
        shelf.shown = false;
        browser.shown = false;
        drafts.shown = false;
        finder.open(query);
    }

    // The cards stand beside the sheet at the foot of the screen, where you are looking; over its
    // edge when the screen is too narrow for both.
    function besideX(cardWidth): real {
        return pt.browserSide === "left" ? Math.max(20, view.sheetX - 50 - cardWidth) : Math.max(20, Math.min(width - cardWidth - 20, view.sheetX + view.sheetWidth + 50));
    }

    function footY(cardHeight): real {
        return Math.max(20, height - cardHeight - pt.cardGap);
    }

    function showDrafts() {
        putAway();
        drafts.open();
    }

    function browse(projectsOnly) {
        palette.shown = false;
        help.shown = false;
        drafts.shown = false;
        browser.open(service.note ? service.note.template : "plain", projectsOnly === true);
    }

    // A note remembers its sheet. The journal page only takes calendars, and then every day
    // gets it; any other template opens a new note next to it.
    function pick(name) {
        // A book has a page of its own, so this sheet stays what it is.
        const header = templates.named(name).header;

        if (header && header.type === "book" && !(service.note && service.note.template === name)) {
            findBook("");
            return;
        }
        if (changing || saving || !service.note) {
            pendingPick = name;
            return;
        }
        if (interview) {
            newNoteRequested(name);
            return;
        }
        if (name === service.note.template)
            return;

        const template = templates.named(name);
        const isJournal = service.note.id.startsWith("journal-");
        const type = template.header ? template.header.type : "";

        if (isJournal && type !== "calendar" && type !== "month") {
            newNoteRequested(name);
            return;
        }

        const untouched = view.text.trim().length === 0 || view.text === String(view.template.text || "");

        leave();
        arrive(() => {
            view.template = template;
            if (untouched)
                view.load(String(template.text || ""));
            service.useTemplate(name, untouched ? "" : view.text);
            service.keptText = view.text;
            if (untouched)
                settledText = view.text;
            if (isJournal)
                set("journalTemplate", name, "Journal page");
            say("Sheet: " + (template.title || name), false);
        });
    }

    function handleKey(event): bool {
        const enter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter;
        const modifierOnly = [Qt.Key_Shift, Qt.Key_Control, Qt.Key_Alt, Qt.Key_AltGr, Qt.Key_Meta].indexOf(event.key) >= 0;

        if (event.key === Qt.Key_F1) {
            help.shown = !help.shown;
            return true;
        }
        if (help.shown && !modifierOnly) {
            help.shown = false;
            // Esc only closes the card. Everything else also does its own job.
            if (event.key === Qt.Key_Escape)
                return true;
        }

        if (event.key === Qt.Key_Escape && filling) {
            books.stop();
            say("Stopped. Nothing was filled in.", false);
            return true;
        }
        if (event.key === Qt.Key_Escape) {
            // With Shift only a draft, for what should not be in Logseq.
            if (event.modifiers & Qt.ShiftModifier)
                dismiss();
            else
                close();
            return true;
        }
        // Do not make anyone wait for the typing.
        if (question.length > 0 && !modifierOnly)
            typeAll();
        if (enter && (event.modifiers & Qt.ControlModifier)) {
            save();
            return true;
        }
        if (enter && interview) {
            if (event.modifiers & Qt.ShiftModifier)
                view.editor.insert(view.cursorPosition, "\n");
            else
                answerQuestion();
            return true;
        }
        if (event.key === Qt.Key_J && event.modifiers === (Qt.ControlModifier | Qt.ShiftModifier)) {
            if (!saving && !changing)
                moveRequested();
            return true;
        }
        if ((event.key === Qt.Key_PageUp || event.key === Qt.Key_PageDown) && (event.modifiers & ~Qt.KeypadModifier) === Qt.AltModifier) {
            if (!saving && !changing)
                stepRequested(event.key === Qt.Key_PageUp ? "older" : "newer");
            return true;
        }
        if (event.key === Qt.Key_D && event.modifiers === Qt.ControlModifier) {
            if (!saving)
                showDrafts();
            return true;
        }
        if (event.key === Qt.Key_B && event.modifiers === Qt.ControlModifier) {
            if (!saving)
                showShelf("");
            return true;
        }
        if (event.key === Qt.Key_J && event.modifiers === Qt.ControlModifier) {
            if (!saving && !changing)
                journalRequested();
            return true;
        }
        if (look(event))
            return true;
        return extraKeys !== null && extraKeys(event);
    }

    PlatenView {
        id: view

        anchors.fill: parent
        pt: rootPlatenDesk.pt
        questionMark: rootPlatenDesk.interview ? rootPlatenDesk.mark : ""
        readOnly: rootPlatenDesk.asking || rootPlatenDesk.filling || rootPlatenDesk.question.length > 0 || rootPlatenDesk.saving || rootPlatenDesk.changing || !rootPlatenDesk.shown
        keyHandler: event => rootPlatenDesk.handleKey(event)

        onSounded: (code, loudness) => {
            if (rootPlatenDesk.sounds)
                rootPlatenDesk.sounds.play(code, loudness);
        }

        onTextChanged: {
            if (note.isError)
                rootPlatenDesk.say("", false);
            if (rootPlatenDesk.shown && !rootPlatenDesk.saving && !rootPlatenDesk.changing && rootPlatenDesk.question.length === 0)
                keepTimer.start();
        }
    }

    // Not started again by every letter: someone who types without a pause needs it most.
    Timer {
        id: keepTimer

        interval: 1500
        onTriggered: rootPlatenDesk.keep()
    }

    Connections {
        target: rootPlatenDesk.service

        function onOpened(answer) {
            rootPlatenDesk.arrive(() => rootPlatenDesk.put(answer));
        }

        function onStayed(message) {
            rootPlatenDesk.release();
            rootPlatenDesk.say(message, false);
        }

        function onSaved(message, attention) {
            rootPlatenDesk.saving = false;
            rootPlatenDesk.settledText = view.text;
            rootPlatenDesk.isDraft = false;
            if (attention) {
                rootPlatenDesk.say(message, true);
                return;
            }
            rootPlatenDesk.announced("Saved", message.replace(/^Saved to /, "To "));
            view.eject();
            ejectTimer.start();
        }

        function onFailed(message) {
            // Do not hold anyone here: the next Esc closes, and keeps the draft.
            if (rootPlatenDesk.saving) {
                rootPlatenDesk.settledText = view.text;
                rootPlatenDesk.isDraft = true;
            }
            rootPlatenDesk.saving = false;
            // The next note did not open: the old sheet comes back as it was.
            if (rootPlatenDesk.changing && view.away === 0 && !downAnimation.running)
                rootPlatenDesk.release();
            else if (rootPlatenDesk.changing)
                rootPlatenDesk.arrive(() => {});
            rootPlatenDesk.say(message, true);
        }
    }

    // An edited template file moves the open sheet at once.
    Connections {
        target: rootPlatenDesk.templates

        function onAllChanged() {
            if (rootPlatenDesk.service.note && !rootPlatenDesk.changing)
                view.template = rootPlatenDesk.templates.named(rootPlatenDesk.service.note.template);
        }
    }

    Timer {
        id: ejectTimer

        interval: rootPlatenDesk.pt.ejectDuration
        onTriggered: rootPlatenDesk.closeRequested()
    }

    Rectangle {
        anchors.fill: note
        anchors.margins: -14
        radius: 12
        color: Qt.rgba(0, 0, 0, 0.55)
        opacity: note.opacity
    }

    Text {
        id: note

        property bool isError: false

        anchors.horizontalCenter: parent.horizontalCenter
        y: 48
        width: Math.min(implicitWidth, 860, rootPlatenDesk.width - 80)
        opacity: 0
        color: isError ? rootPlatenDesk.pt.messageErrorColor : rootPlatenDesk.pt.messageColor
        font.pixelSize: rootPlatenDesk.pt.messagePixelSize
        horizontalAlignment: Text.AlignHCenter
        textFormat: Text.PlainText
        wrapMode: Text.Wrap

        Behavior on opacity {
            NumberAnimation {
                duration: 200
            }
        }
    }

    PlatenHelp {
        id: help

        x: rootPlatenDesk.besideX(width * scale)
        y: rootPlatenDesk.footY(height * scale)
        transformOrigin: Item.TopLeft
        scale: Math.min(1, (rootPlatenDesk.width - 40) / width, (rootPlatenDesk.height - 80) / height)
        pt: rootPlatenDesk.pt

        MouseArea {
            anchors.fill: parent
            onClicked: help.shown = false
        }
    }

    PlatenShelf {
        id: shelf

        anchors.centerIn: parent
        width: Math.min(parent.width - 80, 1760)
        height: Math.min(parent.height - 80, 1130)
        z: 1
        pt: rootPlatenDesk.pt
        library: rootPlatenDesk.library

        onChosen: (page, line) => rootPlatenDesk.pageRequested(page, line)
        onOpenRequested: (option, path) => rootPlatenDesk.openRequested(option, path)
        onWanted: title => rootPlatenDesk.findBook(title)
        onInterviewWanted: page => rootPlatenDesk.interviewRequested(page)
        onLooked: (key, value) => rootPlatenDesk.set(key, value, "Shelf")
        onClosed: view.editor.forceActiveFocus()
    }

    PlatenBookFinder {
        id: finder

        x: rootPlatenDesk.besideX(width)
        y: rootPlatenDesk.footY(height)
        maxHeight: parent.height - 80
        pt: rootPlatenDesk.pt
        books: rootPlatenDesk.books

        onPageReady: (page, message) => {
            rootPlatenDesk.pendingMessage = message;
            rootPlatenDesk.pageRequested(page, "");
        }
        onClosed: view.editor.forceActiveFocus()
    }

    PlatenDrafts {
        id: drafts

        x: rootPlatenDesk.besideX(width)
        y: rootPlatenDesk.footY(height)
        maxHeight: parent.height - 80
        pt: rootPlatenDesk.pt
        service: rootPlatenDesk.service
        templates: rootPlatenDesk.templates

        onChosen: (id, template) => rootPlatenDesk.draftRequested(id, template)
        onClosed: view.editor.forceActiveFocus()
    }

    // How an interview works, for as long as there is one. On an empty sheet the drafts, gone with
    // the first letter.
    Text {
        readonly property int count: drafts.rows.length
        readonly property string wait: askTimer.seconds > 1 ? "  " + askTimer.seconds + " s" : ""
        readonly property bool isDraftHint: rootPlatenDesk.isFresh && count > 0 && view.text === rootPlatenDesk.settledText

        anchors.horizontalCenter: parent.horizontalCenter
        y: 48
        opacity: (rootPlatenDesk.interview || rootPlatenDesk.filling || isDraftHint) && !rootPlatenDesk.changing && note.opacity === 0 && !drafts.shown && !shelf.shown ? 0.75 : 0
        color: rootPlatenDesk.pt.messageColor
        font.pixelSize: 16
        text: rootPlatenDesk.filling ? "Filling in what is missing…" + wait + "   Esc: stop"
            : rootPlatenDesk.asking ? (rootPlatenDesk.books.job === "compose" ? "Writing the note from your answers…" : "Reading your answer…") + wait + "   Esc: later"
            : rootPlatenDesk.interview ? "Enter: answer  ·  Shift+Enter: new line  ·  Ctrl+Enter: write the note  ·  Esc: later"
            : count === 1 ? "1 draft is not in Logseq  ·  Ctrl+D" : count + " drafts are not in Logseq  ·  Ctrl+D"

        Behavior on opacity {
            NumberAnimation {
                duration: 200
            }
        }
    }

    PlatenBrowser {
        id: browser

        x: rootPlatenDesk.besideX(width)
        y: rootPlatenDesk.footY(height)
        maxHeight: parent.height - 80
        pt: rootPlatenDesk.pt
        templates: rootPlatenDesk.templates

        onChosen: name => rootPlatenDesk.pick(name)
        onClosed: view.editor.forceActiveFocus()
    }

    // A Shortcut, so it works whichever part has the keys.
    Shortcut {
        sequence: "Ctrl+/"
        enabled: rootPlatenDesk.shown && !rootPlatenDesk.saving
        onActivated: rootPlatenDesk.togglePalette()
    }

    PlatenCommands {
        id: commands

        desk: rootPlatenDesk
    }

    PlatenPalette {
        id: palette

        anchors.fill: parent
        z: 2
        pt: rootPlatenDesk.pt
        commands: commands
        backdrop: shelf.shown ? shelf : view
        // The shelf lies over the sheet, so there is nothing to stand beside.
        paneX: shelf.shown ? (width - paneWidth) / 2 : rootPlatenDesk.besideX(paneWidth)
        paneFoot: shelf.shown ? shelf.y + shelf.height - 24 : height - rootPlatenDesk.pt.cardGap

        onChosen: command => rootPlatenDesk.runCommand(command)
        onClosed: {
            if (rootPlatenDesk.lastFocus)
                rootPlatenDesk.lastFocus.forceActiveFocus();
            else
                rootPlatenDesk.takeKeys();
        }
    }

    Timer {
        id: noteTimer

        onTriggered: note.opacity = 0
    }
}
