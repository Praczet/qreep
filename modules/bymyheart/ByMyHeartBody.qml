import QtQuick
import QtQuick.Effects
import "../../components"
import "../kip"

// Everything on the page: the library, or one text with its lector. No Quickshell in
// here, so it can be drawn with made-up data.
FocusScope {
    id: rootByMyHeartBody

    required property QtObject st
    required property QtObject service
    required property QtObject lector
    required property QreepEntrance entrance
    // Playback speed in percent, as the settings keep it.
    property string speed: "100"

    readonly property var text: service.text
    readonly property var steps: text ? text.passages[Math.min(service.passage, text.passages.length - 1)] : []
    readonly property var words: cues.words(steps)
    // The next word you owe in this step, or -1.
    readonly property int cursor: service.stage > 0 ? cues.nextHidden(words, at, service.stage, round, revealed) : -1
    // A Markdown file: no stages, no plant, and sound only when you ask for it.
    readonly property bool reading: text !== null && text.reading === true
    readonly property bool voiced: steps.some(step => !step.silent) && steps.every(step => step.silent || step.audio.length > 0)
    property int at: 0
    property int round: 0
    property var revealed: ({})
    property bool voicesOpen: false
    property Item wordItem: null
    // Something lies over the page.
    readonly property real softness: Math.max(help.presence, openWith.presence, view.presence, drawing.presence, contents.presence)
    // The step whose picture `i` chose, `ofCover` for the book's, or -1.
    property int chosen: -1
    // The code beside an open diagram.
    property bool coded: false
    readonly property int ofCover: -2
    // The step of the word you clicked last.
    property int askedStep: -1

    signal codedPicked(bool coded)
    signal closeRequested
    // An entry of KipTheme.markdownOpeners, for the file you read.
    signal openRequested(var option)
    signal speedPicked(string speed)
    // The file as a mind map, at the place in front of you.
    signal mapRequested(var place)

    focus: true

    ByMyHeartCues {
        id: cues
    }

    // Coming from the map: shows which sentence, then lets you read on.
    Timer {
        id: pointing

        interval: 3200
        Component.onCompleted: running = rootByMyHeartBody.service.marked >= 0
    }

    Connections {
        target: rootByMyHeartBody.service

        function onMarkedChanged() {
            if (rootByMyHeartBody.service.marked >= 0)
                pointing.restart();
        }

        function onPassageChanged() {
            rootByMyHeartBody.startOver();
        }

        function onStageChanged() {
            rootByMyHeartBody.startOver();
        }

        function onSampleReady(audio) {
            rootByMyHeartBody.lector.sayOnce(audio);
        }

        function onPassageReady(passage) {
            if (rootByMyHeartBody.reading && passage === rootByMyHeartBody.service.passage)
                rootByMyHeartBody.read("listen");
        }

        function onWordReady(audio) {
            rootByMyHeartBody.lector.sayOnce(audio);
        }
    }

    function voiceName(voice) {
        return voice.split("_").map(part => part.charAt(0).toUpperCase() + part.slice(1)).join(" ");
    }

    function startOver() {
        lector.stop();
        closeWord();
        chosen = -1;
        at = 0;
        revealed = {};
    }

    function closeWord() {
        service.word = null;
        wordItem = null;
    }

    // How a word is said, and what it means in its sentence.
    function askAbout(word, item, sentence, place) {
        lector.stop();
        voicesOpen = false;
        wordItem = item;
        service.askWord(word);
        service.askMeaning(sentence, place);
    }

    // `i`: the next picture or diagram of the passage in front, and then the cover.
    function chooseNext() {
        const all = steps.map((step, index) => step.pictures || step.diagram ? index : -1).filter(index => index >= 0).concat(cover.visible ? [ofCover] : []);

        if (all.length === 0)
            return;
        closeWord();
        chosen = all[(all.indexOf(chosen) + 1) % all.length];
    }

    function lookAt(step) {
        const round = step === ofCover ? cover.round : step >= 0 ? cylinder.roundOf(step) : null;

        if (!round)
            return;
        closeWord();
        chosen = step;
        if (step !== ofCover && steps[step].diagram)
            drawing.open(steps[step].diagram, round);
        else
            view.open(step === ofCover ? cover.pictures : steps[step].pictures, round);
    }

    function openContents() {
        closeWord();
        voicesOpen = false;
        contents.open();
    }

    function goTo(index) {
        if (text && index >= 0 && index < text.passages.length)
            service.passage = index;
    }

    function scroll(delta, smooth) {
        if (text && !voicesOpen && softness === 0)
            cylinder.scroll(delta, smooth);
    }

    // The same stage again takes other words.
    function setStage(stage) {
        if (stage === service.stage) {
            round += 1;
            startOver();
        } else {
            service.stage = stage;
        }
    }

    function read(mode) {
        if (lector.mode === mode) {
            lector.stop();
            return;
        }
        if (!voiced)
            return;
        closeWord();
        lector.steps = steps;
        // A text starts with its title.
        lector.opening = service.passage === 0 && !reading ? text.titleAudio || "" : "";
        lector.start(mode, 0);
    }

    // The sentence he reads, or the one of the open word card, or the passage in front.
    function openMap() {
        mapRequested(service.placeAt(lector.active ? lector.step : service.word ? askedStep : -1));
    }

    // Space: he reads, or stops. In a file his voice is made first, for this passage.
    function listen() {
        if (lector.active)
            lector.stop();
        else if (reading && service.speaking)
            service.stopSpeaking();
        else if (reading && !voiced)
            service.createAudio();
        else
            read("listen");
    }

    function uncover(index, how) {
        const next = Object.assign({}, revealed);

        next[index] = how;
        revealed = next;
    }

    // "I said it": the step appears, so you can compare, and the next one is due.
    function stepDone() {
        if (service.stage === 0 || at >= steps.length) {
            goTo(service.passage + 1);
            return;
        }
        const next = Object.assign({}, revealed);
        words.forEach((word, index) => {
            if (word.step === at && !next[index])
                next[index] = true;
        });
        revealed = next;
        at += 1;
    }

    function stepBack() {
        if (at === 0)
            return;
        const next = Object.assign({}, revealed);
        at -= 1;
        words.forEach((word, index) => {
            if (word.step >= at)
                delete next[index];
        });
        revealed = next;
    }

    function peek() {
        if (cursor >= 0)
            uncover(cursor, "peek");
    }

    function toggleLearned() {
        service.setLearned(text.learned.length === 0);
    }

    // The innermost thing closes first.
    function closeInnermost() {
        if (service.word)
            closeWord();
        else if (voicesOpen)
            voicesOpen = false;
        else if (chosen !== -1)
            chosen = -1;
        else if (lector.active)
            lector.stop();
        else if (service.adding)
            service.adding = false;
        else if (text && !reading)
            service.leave();
        else
            closeRequested();
        forceActiveFocus();
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            closeInnermost();
        } else if (event.key === Qt.Key_F1) {
            help.open();
        } else if (reading && event.key === Qt.Key_O && event.modifiers === Qt.ControlModifier) {
            openWith.open();
        } else if (service.adding || (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
            return;
        } else if (!text) {
            if (event.key === Qt.Key_Down)
                library.move(1);
            else if (event.key === Qt.Key_Up)
                library.move(-1);
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                library.openSelected();
            else
                return;
        } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Left) {
            goTo(service.passage - 1);
        } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Right) {
            goTo(service.passage + 1);
        } else if (event.key === Qt.Key_Space) {
            listen();
        } else if (reading && event.key === Qt.Key_M) {
            openMap();
        } else if (reading && event.key === Qt.Key_I) {
            chooseNext();
        } else if (reading && event.key === Qt.Key_T) {
            openContents();
        } else if (reading && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) {
            lookAt(chosen);
        } else if (reading) {
            return;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            stepDone();
        } else if (event.key === Qt.Key_Backspace) {
            stepBack();
        } else if (event.key === Qt.Key_P) {
            peek();
        } else if (event.key === Qt.Key_L) {
            toggleLearned();
        } else if (event.key === Qt.Key_E) {
            read("echo");
        } else if (event.key === Qt.Key_T) {
            read("together");
        } else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_6) {
            setStage(event.key - Qt.Key_1);
        } else {
            return;
        }
        event.accepted = true;
    }

    // A click on nothing closes what is open on top.
    MouseArea {
        anchors.fill: parent
        onClicked: {
            rootByMyHeartBody.closeWord();
            rootByMyHeartBody.voicesOpen = false;
            rootByMyHeartBody.forceActiveFocus();
        }
    }

    ByMyHeartLibrary {
        id: library

        anchors.fill: parent
        anchors.bottomMargin: 40
        visible: !rootByMyHeartBody.text
        layer.enabled: rootByMyHeartBody.softness > 0
        layer.effect: QySoften {
            amount: rootByMyHeartBody.softness
        }
        st: rootByMyHeartBody.st
        service: rootByMyHeartBody.service
        entrance: rootByMyHeartBody.entrance
    }

    // Wider than the page, so the round pictures left of it go soft too and are not cut.
    Item {
        id: sheet

        x: -rootByMyHeartBody.st.pictureGutter
        width: parent.width + rootByMyHeartBody.st.pictureGutter * 2
        height: parent.height
        visible: rootByMyHeartBody.text !== null
        layer.enabled: rootByMyHeartBody.softness > 0
        layer.effect: QySoften {
            amount: rootByMyHeartBody.softness
            // A diagram and the contents have no pane of their own, so the text leaves them the page.
            kept: drawing.showing || contents.showing ? 0 : 0.5
        }
    }

    Item {
        id: reader

        parent: sheet
        x: -sheet.x
        width: rootByMyHeartBody.width
        height: rootByMyHeartBody.height

        // The title keeps its line with the text below it, so the cover stands in the gutter.
        QyPicture {
            id: cover

            x: -width - 20
            y: titles.y + (titles.height - height) / 2
            pictures: rootByMyHeartBody.text && rootByMyHeartBody.text.pictures || []
            size: rootByMyHeartBody.st.coverSize
            tone: rootByMyHeartBody.st.accentColor
            iconFontFamily: rootByMyHeartBody.st.codeFamily
            chosen: rootByMyHeartBody.chosen === rootByMyHeartBody.ofCover
            opacity: rootByMyHeartBody.entrance.shown(0)
            transform: Translate {
                y: rootByMyHeartBody.entrance.rise(0)
            }
            onClicked: rootByMyHeartBody.lookAt(rootByMyHeartBody.ofCover)
        }

        Text {
            readonly property var day: rootByMyHeartBody.text && rootByMyHeartBody.text.day || null

            visible: day !== null
            x: -width - 20
            y: titles.y + (titles.height - height) / 2
            text: day ? day.day : ""
            color: rootByMyHeartBody.st.accentColor
            font.pixelSize: rootByMyHeartBody.st.dayPixelSize
            font.weight: Font.Light
            opacity: rootByMyHeartBody.entrance.shown(0)
            transform: Translate {
                y: rootByMyHeartBody.entrance.rise(0)
            }
        }

        Column {
            id: titles

            width: parent.width - voicePill.width - (rootByMyHeartBody.reading ? mapPill.width : plant.width) - 60
            opacity: rootByMyHeartBody.entrance.shown(0)
            transform: Translate {
                y: rootByMyHeartBody.entrance.rise(0)
            }

            ByMyHeartTitle {
                width: parent.width
                height: implicitHeight
                st: rootByMyHeartBody.st
                cues: cues
                // The number of the day stands beside it already.
                title: rootByMyHeartBody.text ? rootByMyHeartBody.text.day?.weekday ?? rootByMyHeartBody.text.title : ""
                speaking: rootByMyHeartBody.lector.sayingTitle
                onWordClicked: (word, item) => {
                    rootByMyHeartBody.askedStep = -1;
                    rootByMyHeartBody.askAbout(word.text, item, title, word.place);
                }
            }

            Text {
                width: parent.width
                text: rootByMyHeartBody.text ? rootByMyHeartBody.text.author : ""
                textFormat: Text.PlainText
                color: rootByMyHeartBody.st.faintColor
                font.pixelSize: 14
                elide: Text.ElideRight
            }
        }

        // The same plant as in the list. Click it when you know the text.
        ByMyHeartPlant {
            id: plant

            visible: !rootByMyHeartBody.reading
            anchors.right: parent.right
            y: -6
            opened: rootByMyHeartBody.text ? rootByMyHeartBody.text.opened : 0
            learned: rootByMyHeartBody.text !== null && rootByMyHeartBody.text.learned.length > 0
            tone: rootByMyHeartBody.st.plantColor
            reveal: rootByMyHeartBody.entrance.reveal(0)
            opacity: plantMouse.containsMouse ? 1 : 0.85

            Behavior on opacity {
                NumberAnimation {
                    duration: 300
                }
            }

            MouseArea {
                id: plantMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: rootByMyHeartBody.toggleLearned()
            }
        }

        QyButton {
            id: voicePill

            anchors.right: rootByMyHeartBody.reading ? parent.right : plant.left
            anchors.rightMargin: rootByMyHeartBody.reading ? 0 : 18
            y: 6
            tokens: rootByMyHeartBody.st.look
            text: rootByMyHeartBody.text ? "read by " + rootByMyHeartBody.voiceName(rootByMyHeartBody.text.voice) : ""
            checked: rootByMyHeartBody.voicesOpen
            opacity: rootByMyHeartBody.entrance.shown(0)
            onClicked: {
                rootByMyHeartBody.closeWord();
                rootByMyHeartBody.voicesOpen = !rootByMyHeartBody.voicesOpen;
            }
        }

        QyButton {
            id: mapPill

            visible: rootByMyHeartBody.reading
            anchors.right: voicePill.left
            anchors.rightMargin: 10
            y: 6
            tokens: rootByMyHeartBody.st.look
            icon: rootByMyHeartBody.st.mapIcon
            iconPixelSize: 21
            opacity: rootByMyHeartBody.entrance.shown(0)
            onClicked: rootByMyHeartBody.openMap()
        }

        ByMyHeartCylinder {
            id: cylinder

            anchors.top: parent.top
            anchors.bottom: controls.top
            anchors.topMargin: 84
            anchors.bottomMargin: 6
            // Room for the round pictures, left of the text.
            x: -gutter
            width: parent.width + gutter
            gutter: rootByMyHeartBody.reading ? rootByMyHeartBody.st.pictureGutter : 0
            chosen: rootByMyHeartBody.chosen
            opacity: rootByMyHeartBody.entrance.shown(1)
            transform: Translate {
                y: rootByMyHeartBody.entrance.rise(1)
            }
            st: rootByMyHeartBody.st
            cues: cues
            text: rootByMyHeartBody.text
            passage: rootByMyHeartBody.service.passage
            stage: rootByMyHeartBody.service.stage
            round: rootByMyHeartBody.round
            at: rootByMyHeartBody.at
            cursor: rootByMyHeartBody.cursor
            spokenStep: rootByMyHeartBody.lector.active && rootByMyHeartBody.lector.phase !== "count" ? rootByMyHeartBody.lector.step : pointing.running ? rootByMyHeartBody.service.marked : -1
            revealed: rootByMyHeartBody.revealed
            // No sharp words under the glass card.
            layer.enabled: pane.glass !== null
            layer.effect: MultiEffect {
                autoPaddingEnabled: false
                maskEnabled: true
                maskInverted: true
                maskSource: pane
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1
            }

            onPassagePicked: index => rootByMyHeartBody.goTo(index)
            onPicturePicked: step => rootByMyHeartBody.lookAt(step)
            onWordClicked: (index, word, item) => {
                const body = rootByMyHeartBody;

                if (cues.look(body.words[index], index, body.service.stage, body.round) !== "full" && !body.revealed[index]) {
                    body.uncover(index, "peek");
                    return;
                }
                body.askedStep = body.words[index].step;
                body.askAbout(word, item, body.steps[body.words[index].step].text, body.words[index].place);
            }
        }

        Column {
            id: controls

            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 20
            opacity: rootByMyHeartBody.entrance.shown(2)
            transform: Translate {
                y: rootByMyHeartBody.entrance.rise(2)
            }

            // One line that says what is going on, and nothing when nothing is.
            // The width is fixed because a Column skips an item without one, and an
            // empty line that gave up its place would make the whole text jump.
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 200
                height: 26
                horizontalAlignment: Text.AlignHCenter
                text: {
                    const lector = rootByMyHeartBody.lector;

                    if (rootByMyHeartBody.service.error.length > 0)
                        return "";
                    if (lector.phase === "count")
                        return String(lector.countdown);
                    if (lector.phase === "yours")
                        return "your turn";
                    return "";
                }
                color: rootByMyHeartBody.st.accentColor
                font.pixelSize: 20
                font.weight: Font.Light
            }

            ByMyHeartWave {
                id: wave

                // It is the line of the contents now.
                opacity: contents.showing ? 0 : 1
                anchors.horizontalCenter: parent.horizontalCenter
                visible: count > 1
                st: rootByMyHeartBody.st
                cues: cues
                count: rootByMyHeartBody.text ? rootByMyHeartBody.text.passages.length : 0
                current: rootByMyHeartBody.service.passage
                marks: rootByMyHeartBody.reading ? rootByMyHeartBody.text.sections : null
                reveal: rootByMyHeartBody.entrance.reveal(2)
                onPicked: index => rootByMyHeartBody.goTo(index)
            }

            QySegmented {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: !rootByMyHeartBody.reading
                tokens: rootByMyHeartBody.st.look
                options: cues.stages
                current: cues.stages[rootByMyHeartBody.service.stage]
                onPicked: option => rootByMyHeartBody.setStage(cues.stages.indexOf(option))
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 10

                Repeater {
                    model: [["listen", "Listen"], ["echo", "Echo"], ["together", "Together"]]

                    QyButton {
                        required property var modelData

                        visible: rootByMyHeartBody.reading ? modelData[0] === "listen" && !create.visible : rootByMyHeartBody.voiced
                        tokens: rootByMyHeartBody.st.look
                        text: modelData[1]
                        checked: rootByMyHeartBody.lector.mode === modelData[0]
                        onClicked: rootByMyHeartBody.reading ? rootByMyHeartBody.listen() : rootByMyHeartBody.read(modelData[0])
                    }
                }

                QySegmented {
                    visible: rootByMyHeartBody.voiced
                    tokens: rootByMyHeartBody.st.look
                    options: ["70 %", "85 %", "100 %"]
                    current: rootByMyHeartBody.speed + " %"
                    onPicked: option => rootByMyHeartBody.speedPicked(option.replace(" %", ""))
                }

                // Shown until the whole text has a voice; it fills while he records.
                Rectangle {
                    id: create

                    readonly property bool busy: rootByMyHeartBody.service.speaking && rootByMyHeartBody.service.total > 0 && rootByMyHeartBody.service.made < rootByMyHeartBody.service.total

                    visible: rootByMyHeartBody.reading ? rootByMyHeartBody.service.speaking : rootByMyHeartBody.text !== null && rootByMyHeartBody.text.spoken < rootByMyHeartBody.text.sentences
                    width: createText.implicitWidth + 40
                    height: rootByMyHeartBody.st.look.buttonHeight
                    radius: rootByMyHeartBody.st.look.controlRadius
                    color: createMouse.containsMouse && !busy ? rootByMyHeartBody.st.look.hoverColor : rootByMyHeartBody.st.look.selectedColor
                    clip: true

                    Rectangle {
                        width: create.busy ? parent.width * rootByMyHeartBody.service.made / rootByMyHeartBody.service.total : 0
                        height: parent.height
                        radius: parent.radius
                        color: Qt.alpha(rootByMyHeartBody.st.accentColor, 0.3)

                        Behavior on width {
                            NumberAnimation {
                                duration: 400
                            }
                        }
                    }

                    Text {
                        id: createText

                        anchors.centerIn: parent
                        text: !rootByMyHeartBody.service.speaking ? "Create audio" : create.busy && rootByMyHeartBody.service.made > 0 ? rootByMyHeartBody.service.made + " of " + rootByMyHeartBody.service.total : "waking the lector…"
                        color: rootByMyHeartBody.st.accentColor
                        font.pixelSize: rootByMyHeartBody.st.look.bodyPixelSize
                    }

                    MouseArea {
                        id: createMouse

                        anchors.fill: parent
                        enabled: !rootByMyHeartBody.service.speaking
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: rootByMyHeartBody.service.createAudio()
                    }
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: rootByMyHeartBody.reading ? "<span style=\"white-space:pre\">↑ ↓  move      space  listen      t  contents      m  <span style=\"font-size:18px\">" + rootByMyHeartBody.st.mapIcon + "</span>      f1  help      esc  close</span>" : rootByMyHeartBody.service.stage === 0 ? (rootByMyHeartBody.voiced ? "space  listen      " : "") + "1–6  fade      ↑ ↓  passage      f1  help" : "enter  said it      p  peek      backspace  back      ↑ ↓  passage      f1  help"
                textFormat: rootByMyHeartBody.reading ? Text.RichText : Text.PlainText
                color: rootByMyHeartBody.st.faintColor
                font.pixelSize: 12
            }
        }

        // --- on top of the text ---------------------------------------------------------
        // Where the open glass lies on the text. Only one is open at a time.
        Item {
            id: pane

            readonly property QyGlass glass: wordCard.visible ? wordCard : voiceCard.visible ? voiceCard : null

            width: cylinder.width
            height: cylinder.height
            visible: false
            layer.enabled: glass !== null

            Rectangle {
                x: pane.glass ? pane.glass.x - cylinder.x : 0
                y: pane.glass ? pane.glass.y - cylinder.y : 0
                width: pane.glass ? pane.glass.width : 0
                height: pane.glass ? pane.glass.height : 0
                radius: pane.glass ? pane.glass.radius : 0
            }
        }

        QyGlass {
            id: wordCard

            readonly property var word: rootByMyHeartBody.service.word
            readonly property point below: visible && rootByMyHeartBody.wordItem ? rootByMyHeartBody.wordItem.mapToItem(reader, 0, rootByMyHeartBody.wordItem.height) : Qt.point(0, 0)

            visible: word !== null && rootByMyHeartBody.wordItem !== null
            x: Math.max(0, Math.min(reader.width - width, below.x - 18))
            // Above the word when there is no text left below it to lie on. For a word of the
            // title it starts under the author, whose name it could not soften.
            y: below.y + height <= cylinder.y + cylinder.height || !rootByMyHeartBody.wordItem ? Math.max(below.y, cylinder.y - 12) : below.y - rootByMyHeartBody.wordItem.height - height
            width: wordColumn.width + 40
            height: wordColumn.height + 28
            st: rootByMyHeartBody.st
            behind: cylinder

            // Clicking the card says it again, and does not fall through to the text.
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (wordCard.word.audio && !rootByMyHeartBody.reading)
                        rootByMyHeartBody.lector.sayOnce(wordCard.word.audio);
                }
            }

            Column {
                id: wordColumn

                anchors.centerIn: parent
                spacing: 2

                Text {
                    text: wordCard.word ? wordCard.word.word : ""
                    textFormat: Text.PlainText
                    color: rootByMyHeartBody.st.textColor
                    font.pixelSize: 24
                    font.weight: Font.Light
                }

                Text {
                    visible: text.length > 0
                    text: wordCard.word && wordCard.word.ipa ? "/" + wordCard.word.ipa + "/" + (rootByMyHeartBody.service.meaning && rootByMyHeartBody.service.meaning.meaning ? "   " + rootByMyHeartBody.service.meaning.meaning.pos : "") : ""
                    textFormat: Text.PlainText
                    color: rootByMyHeartBody.st.accentColor
                    font.pixelSize: 18
                }

                // Faint while it is only the dictionary's first guess.
                Text {
                    readonly property var found: rootByMyHeartBody.service.meaning

                    visible: text.length > 0
                    width: Math.min(implicitWidth, 320)
                    topPadding: 8
                    bottomPadding: 8
                    text: found && found.meaning ? found.meaning.text : ""
                    textFormat: Text.PlainText
                    wrapMode: Text.WordWrap
                    color: rootByMyHeartBody.st.textColor
                    opacity: found && found.settled ? 1 : 0.45
                    font.pixelSize: 16
                    font.weight: Font.Light
                    lineHeight: 1.15

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 400
                        }
                    }
                }

                Text {
                    visible: !rootByMyHeartBody.reading
                    text: wordCard.word && wordCard.word.audio ? "click to hear it again" : "getting the voice…"
                    color: rootByMyHeartBody.st.dimColor
                    font.pixelSize: 12
                }
            }
        }

        QyGlass {
            id: voiceCard

            visible: rootByMyHeartBody.voicesOpen && rootByMyHeartBody.text !== null
            anchors.right: parent.right
            y: voicePill.y + voicePill.height + 10
            width: 380
            height: voiceColumn.height + 44
            radius: 24
            st: rootByMyHeartBody.st
            behind: cylinder

            MouseArea {
                anchors.fill: parent
            }

            Column {
                id: voiceColumn

                anchors.centerIn: parent
                width: parent.width - 44
                spacing: 16

                QySegmented {
                    tokens: rootByMyHeartBody.st.look
                    options: rootByMyHeartBody.service.accents.map(entry => entry.label)
                    current: rootByMyHeartBody.text ? rootByMyHeartBody.text.accentLabel : ""
                    onPicked: option => rootByMyHeartBody.service.setVoice("--accent", rootByMyHeartBody.service.accents.find(entry => entry.label === option).id)
                }

                Flow {
                    width: parent.width
                    spacing: 8

                    Repeater {
                        model: rootByMyHeartBody.text ? rootByMyHeartBody.text.voices : []

                        QyButton {
                            required property string modelData

                            tokens: rootByMyHeartBody.st.look
                            text: rootByMyHeartBody.voiceName(modelData)
                            checked: rootByMyHeartBody.text !== null && rootByMyHeartBody.text.voice === modelData
                            onClicked: rootByMyHeartBody.service.setVoice("--voice", modelData)
                        }
                    }
                }

                Text {
                    width: parent.width
                    wrapMode: Text.Wrap
                    text: rootByMyHeartBody.reading ? "Who reads when you press Listen." : "Pick a voice and it reads you the first line. The first time, that takes a few seconds."
                    color: rootByMyHeartBody.st.dimColor
                    font.pixelSize: 12
                }
            }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: rootByMyHeartBody.text ? 78 : parent.height - 26
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        visible: text.length > 0
        text: rootByMyHeartBody.service.error
        textFormat: Text.PlainText
        color: rootByMyHeartBody.st.errorColor
        font.pixelSize: 14
        elide: Text.ElideRight
    }

    ByMyHeartHelp {
        id: help

        anchors.fill: parent
        st: rootByMyHeartBody.st
        page: !rootByMyHeartBody.text ? "list" : rootByMyHeartBody.reading ? "read" : "learn"
    }

    QyPictureView {
        id: view

        anchors.fill: parent
        st: rootByMyHeartBody.st
    }

    // On the whole screen: a diagram is wider than a column of text.
    QyDiagramView {
        id: drawing

        parent: rootByMyHeartBody.parent
        anchors.fill: parent
        st: rootByMyHeartBody.st
        coded: rootByMyHeartBody.coded

        onCodedPicked: coded => rootByMyHeartBody.codedPicked(coded)
    }

    // On the whole screen, so a long line runs off its edges.
    ByMyHeartContents {
        id: contents

        parent: rootByMyHeartBody.parent
        anchors.fill: parent
        st: rootByMyHeartBody.st
        cues: cues
        text: rootByMyHeartBody.reading ? rootByMyHeartBody.text : null
        wave: wave
        onPicked: (passage, step) => {
            rootByMyHeartBody.goTo(passage);
            Qt.callLater(cylinder.follow, step);
        }
    }

    KipOpenWith {
        id: openWith

        anchors.fill: parent
        kipTheme: rootByMyHeartBody.st.kip
        iconFontFamily: rootByMyHeartBody.st.codeFamily
        path: rootByMyHeartBody.reading ? rootByMyHeartBody.text.slug : ""
        here: "bymyheart"
        onPicked: option => {
            // The map opens at what you were reading.
            if (option.id === "bymymind")
                rootByMyHeartBody.openMap();
            else
                rootByMyHeartBody.openRequested(option);
        }
    }
}
