import QtQuick

// The clerk's terminal: help, the commands of wildpaper, and a clerk who admits nothing.
// The clerk's words are in clerk.json; what wildpaper says is shown as it says it.
CityCard {
    id: rootCityConsole

    // CityDesk: commands, voice, error, busy, run(), stop(), learn(), finished().
    required property QtObject desk
    property var history: []
    property int recalled: -1
    // A command that waits for Y or N: { command, rest }.
    property var pending: null
    property string pendingEffect
    property var suggested: ({ start: 0, options: [] })
    property int suggestion: -1
    property var waiting: []
    property bool greeted: false
    // The last answer to history was that it is being rewritten.
    property bool rewritten: false
    readonly property var voice: desk.voice

    // Something in the city has changed.
    signal happened
    signal dismissed
    // "incidents", "residents", "truth", or "" for where one was.
    signal drawersAsked(string drawer)
    signal numbersAsked(string house)

    channel: 1
    color: ct.consoleColor

    CityConsoleText {
        id: grammar
    }

    component Line: Text {
        color: rootCityConsole.ct.textColor
        textFormat: Text.PlainText
        font.family: "monospace"
        font.pixelSize: rootCityConsole.ct.consolePixelSize
    }

    Line {
        id: title

        x: rootCityConsole.ct.padding
        y: 26
        text: rootCityConsole.voice?.title ?? "TERMINAL 84"
        font.letterSpacing: 2
        opacity: 0.75
    }

    Line {
        anchors.right: parent.right
        anchors.rightMargin: rootCityConsole.ct.padding
        y: 26
        text: rootCityConsole.desk.busy ? "WORKING" : "CH 01"
        opacity: 0.75
    }

    Rectangle {
        id: rule

        x: rootCityConsole.ct.padding
        y: 58
        width: parent.width - 2 * x
        height: 1
        color: rootCityConsole.ct.borderColor
    }

    ListModel {
        id: printed
    }

    ListView {
        id: paper

        anchors.left: rule.left
        anchors.right: rule.right
        anchors.top: rule.bottom
        anchors.bottom: prompt.top
        anchors.topMargin: 16
        anchors.bottomMargin: 14
        clip: true
        model: printed
        spacing: 3
        boundsBehavior: Flickable.StopAtBounds

        delegate: Line {
            required property string kind
            required property string line

            width: paper.width
            text: line
            wrapMode: Text.Wrap
            // Wrapped lines of help stay under their column.
            color: kind === "clerk" || kind === "wrong" ? rootCityConsole.ct.accentColor : kind === "input" ? rootCityConsole.ct.dimColor : rootCityConsole.ct.textColor
            font.weight: kind === "head" ? Font.Bold : Font.Normal
        }
    }

    Item {
        id: prompt

        anchors.left: rule.left
        anchors.right: rule.right
        anchors.bottom: hints.top
        anchors.bottomMargin: 10
        height: 26

        Line {
            id: mark

            text: rootCityConsole.pending ? "Y/N>" : ">"
        }

        // How the word could go on.
        Line {
            anchors.left: field.left
            anchors.leftMargin: field.contentWidth
            text: {
                const option = rootCityConsole.suggested.options[Math.max(0, rootCityConsole.suggestion)] || "";
                const typed = field.text.length - rootCityConsole.suggested.start;

                return field.text.length > 0 && rootCityConsole.suggestion < 0 ? option.slice(typed) : "";
            }
            color: rootCityConsole.ct.faintColor
        }

        TextInput {
            id: field

            anchors.left: mark.right
            anchors.leftMargin: 10
            anchors.right: parent.right
            color: rootCityConsole.ct.textColor
            selectionColor: rootCityConsole.ct.textColor
            selectedTextColor: rootCityConsole.ct.crt ? rootCityConsole.ct.tubeGlassColor : rootCityConsole.ct.windowColor
            font: mark.font
            clip: true
            focus: true
            maximumLength: 400

            cursorDelegate: Rectangle {
                id: block

                width: 10
                height: 20
                color: rootCityConsole.ct.textColor
                visible: field.activeFocus

                Timer {
                    interval: 530
                    repeat: true
                    running: block.visible
                    onTriggered: block.opacity = block.opacity > 0.5 ? 0 : 0.8
                }
            }

            onTextEdited: {
                rootCityConsole.suggestion = -1;
                rootCityConsole.recalled = -1;
            }
            onTextChanged: {
                if (rootCityConsole.suggestion < 0)
                    rootCityConsole.suggest();
            }

            Keys.onPressed: event => {
                event.accepted = true;
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                    rootCityConsole.enter();
                else if (event.key === Qt.Key_Tab)
                    rootCityConsole.tab(1);
                else if (event.key === Qt.Key_Backtab)
                    rootCityConsole.tab(-1);
                else if (event.key === Qt.Key_Up)
                    rootCityConsole.recall(1);
                else if (event.key === Qt.Key_Down)
                    rootCityConsole.recall(-1);
                else if (event.key === Qt.Key_PageUp)
                    paper.contentY = Math.max(paper.originY, paper.contentY - paper.height * 0.8);
                else if (event.key === Qt.Key_PageDown)
                    paper.contentY = Math.max(paper.originY, Math.min(paper.originY + paper.contentHeight - paper.height, paper.contentY + paper.height * 0.8));
                else if (event.key === Qt.Key_L && event.modifiers === Qt.ControlModifier)
                    rootCityConsole.clear();
                else if (event.key === Qt.Key_C && event.modifiers === Qt.ControlModifier && field.selectedText.length === 0)
                    rootCityConsole.interrupt();
                else
                    event.accepted = false;
            }
        }
    }

    Line {
        id: hints

        anchors.left: rule.left
        anchors.right: rule.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        font.pixelSize: rootCityConsole.ct.consolePixelSize - 3
        color: rootCityConsole.ct.faintColor
        elide: Text.ElideRight
        text: {
            const options = rootCityConsole.suggested.options;

            if (rootCityConsole.desk.busy)
                return "Ctrl+C stop it";
            if (rootCityConsole.pending)
                return "Y do it   N forget it";
            if (field.text.length > 0 && options.length > 1)
                return options.map((option, index) => index === rootCityConsole.suggestion ? "[" + option + "]" : option).join("  ");
            return "Tab goes on   ↑ earlier   Ctrl+L clear   Ctrl+T " + (rootCityConsole.ct.ai ? "pull the plug" : rootCityConsole.ct.crt ? "glass" : "old screen") + "   Esc back to the page";
        }
    }

    // Time to read that the departure was noted. Not when somebody left by another way.
    Timer {
        id: leaving

        interval: 1100
        onTriggered: {
            if (rootCityConsole.visible)
                rootCityConsole.dismissed();
        }
    }

    // One line after another, as on paper.
    Timer {
        interval: 18
        repeat: true
        running: rootCityConsole.waiting.length > 0
        onTriggered: {
            const next = rootCityConsole.waiting.shift();

            printed.append(next);
            if (printed.count > 600)
                printed.remove(0, 100);
            // An array does not tell that it got shorter.
            rootCityConsole.waiting = rootCityConsole.waiting.slice();
            Qt.callLater(paper.positionViewAtEnd);
        }
    }

    Connections {
        target: rootCityConsole.desk

        function onFinished(exitCode, stdout, stderr, stopped) {
            if (rootCityConsole.desk.asker === "console")
                rootCityConsole.answer(exitCode, stdout, stderr, stopped);
        }
    }

    function put(lines) {
        waiting = waiting.concat(lines.map(line => ({ kind: line.kind, line: line.text })));
    }

    function chance(list) {
        return grammar.pick(list, Math.floor(Math.random() * 1000));
    }

    function begin() {
        field.forceActiveFocus();
        desk.learn();
        if (greeted)
            return;
        greeted = true;
        put((chance(voice?.greetings) || []).map(text => ({ kind: "clerk", text: text })).concat({ kind: "clerk", text: voice?.start ?? "Type help." }, { kind: "head", text: "" }));
    }

    function clear() {
        waiting = [];
        printed.clear();
    }

    function suggest() {
        suggested = pending ? { start: 0, options: [] } : grammar.complete(desk.commands, field.text);
    }

    // First what all of them share, then one after another.
    function tab(step) {
        const options = suggested.options;

        if (options.length === 0 || pending)
            return;
        const front = field.text.slice(0, suggested.start);

        if (options.length === 1 && suggestion < 0) {
            field.text = front + options[0] + " ";
            return;
        }
        const shared = grammar.common(options);

        if (suggestion < 0 && front.length + shared.length > field.text.length) {
            field.text = front + shared;
            return;
        }
        suggestion = suggestion < 0 ? (step > 0 ? 0 : options.length - 1) : (suggestion + step + options.length) % options.length;
        field.text = front + options[suggestion];
    }

    function recall(step) {
        if (history.length === 0 || pending)
            return;
        recalled = Math.max(-1, Math.min(history.length - 1, recalled + step));
        suggestion = -1;
        field.text = recalled < 0 ? "" : history[history.length - 1 - recalled];
    }

    // Esc: true when it had something to end here.
    function back() {
        if (!pending)
            return false;
        forget();
        return true;
    }

    function forget() {
        pending = null;
        field.text = "";
        put([{ kind: "clerk", text: chance(voice?.forgotten) || "Not done." }]);
    }

    function interrupt() {
        if (desk.busy)
            desk.stop();
        else if (pending)
            forget();
        else
            field.text = "";
    }

    function enter() {
        const line = field.text.trim();

        if (desk.busy) {
            put([{ kind: "clerk", text: voice?.busy ?? "Still working." }]);
            return;
        }
        field.text = "";
        suggestion = -1;
        recalled = -1;
        if (pending) {
            const asked = pending;

            put([{ kind: "input", text: "Y/N> " + line }]);
            if (/^y(es)?$/i.test(line)) {
                pending = null;
                start(asked.command, asked.rest, pendingEffect);
            } else if (/^no?$/i.test(line)) {
                forget();
            } else {
                put([{ kind: "clerk", text: "Y or N." }]);
            }
            return;
        }
        if (line.length === 0)
            return;
        history = history.filter(earlier => earlier !== line).concat(line).slice(-100);
        put([{ kind: "input", text: "> " + line }]);
        obey(line);
    }

    function obey(line) {
        const typed = grammar.meant(line);
        const first = (typed.words[0]?.text ?? "").toLowerCase();
        const remark = voice?.remarks?.[line.toLowerCase().replace(/[?!.]+$/, "")] ?? (first === "sudo" ? voice?.remarks?.sudo : undefined);

        if (typed.open) {
            put([{ kind: "wrong", text: "A quotation mark is missing at the end." }]);
        } else if (first === "clear") {
            clear();
        } else if (first === "refine" || first === "refinement") {
            // "refine 20", "refine b20", "refine building 20"
            numbersAsked(/(\d+)\s*$/.exec(line)?.[1] ?? "");
        } else if (first === "drawers") {
            drawersAsked("");
        } else if (["exit", "quit"].indexOf(first) >= 0) {
            say("exit");
            leaving.restart();
        } else if (remark) {
            put([{ kind: "clerk", text: Array.isArray(remark) ? chance(remark) : remark }]);
        } else if (!desk.commands) {
            put([{ kind: "wrong", text: desk.error.length > 0 ? desk.error : "The list of commands is not here yet. Try again in a second." }]);
            desk.learn();
        } else {
            const found = grammar.find(desk.commands, typed.words);

            if (!found)
                shell(first, typed.words);
            else if (found.command.name === "help" && !found.rest.some(word => word.text.startsWith("-")))
                help(found.rest);
            else
                consider(found.command, found.rest);
        }
    }

    // The clerk's words for a shell word that also does something.
    function say(word) {
        put((grammar.shell(voice, word, Math.floor(Math.random() * 1000)) || []).map(text => ({ kind: "clerk", text: text })));
    }

    // Fingers type ls. These only talk; cd, man and history do a little.
    function shell(first, typed) {
        const rest = typed.slice(1);
        const place = first === "cd" ? grammar.place(rest) : null;

        if (place && place.back) {
            dismissed();
        } else if (place) {
            drawersAsked(place.drawer);
        } else if (first === "man" && rest.length > 0) {
            help(rest);
        } else if (first === "history") {
            const rewriting = voice?.history?.rewriting ?? "";

            // Now and then it is not ready, but never twice in a row.
            rewritten = rewriting.length > 0 && !rewritten && Math.random() < 0.25;
            if (rewritten) {
                put([{ kind: "clerk", text: rewriting }]);
            } else {
                say("history");
                put(grammar.approved(history, voice).map((line, index) => ({ kind: "fact", text: "  " + String(index + 1).padStart(3) + "  " + line })));
            }
        } else {
            const said = grammar.shell(voice, first, Math.floor(Math.random() * 1000));

            if (said)
                put(said.map(text => ({ kind: "clerk", text: text })));
            else
                unknown(typed[0]?.text ?? first);
        }
    }

    function unknown(word) {
        const near = grammar.nearest(desk.commands, word);

        put([{ kind: "clerk", text: chance(voice?.unknown) || "Unknown." }, { kind: "fact", text: "  There is no command " + word + ". " + (near.length > 0 ? "Perhaps " + near + "?" : "help lists them.") }]);
    }

    function help(rest) {
        if (rest.length === 0 || rest[0].text === "all") {
            put(grammar.helpAll(desk.commands, voice, rest.length > 0));
            return;
        }
        const found = grammar.find(desk.commands, rest);

        if (found)
            put(grammar.helpOne(found.command, voice));
        else
            unknown(rest[0].text);
    }

    function consider(command, rest) {
        const effect = grammar.effect(command, rest);

        if (effect === "lasting") {
            pendingEffect = effect;
            pending = { command: command, rest: rest };
            put([{ kind: "clerk", text: voice?.confirm ?? "This lasts." }, { kind: "fact", text: "  " + command.help + " Do it?" }]);
            return;
        }
        start(command, rest, effect);
    }

    function start(command, rest, effect) {
        pendingEffect = effect;
        desk.run(grammar.argv(command, rest, voice?.signature ?? ""), "console");
    }

    function answer(exitCode, stdout, stderr, stopped) {
        const said = grammar.lines(stdout).map(text => ({ kind: "fact", text: "  " + text }));

        if (stopped) {
            put([{ kind: "clerk", text: voice?.stopped ?? "Stopped." }]);
            happened();
        } else if (exitCode !== 0) {
            put([{ kind: "clerk", text: chance(voice?.refused) || "Refused." }].concat(grammar.complaint(stderr, stdout).map(text => ({ kind: "wrong", text: "  " + text }))));
        } else if (pendingEffect === "reads") {
            put(said.length > 0 ? said : [{ kind: "fact", text: "  (nothing)" }]);
        } else {
            put([{ kind: "clerk", text: chance(voice?.approved) || "Done." }].concat(said));
            happened();
        }
    }
}
