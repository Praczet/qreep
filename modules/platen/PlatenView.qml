import QtQuick
import "PlatenWords.js" as Words

// The scene: scrim, sheet, ink, lamp. Plain QtQuick, so it renders without Quickshell too.
// The typing line stays put and the sheet rolls under it, to wherever the cursor is.
Item {
    id: rootPlatenView

    required property QtObject pt
    property alias text: editor.text
    property alias cursorPosition: editor.cursorPosition
    property alias readOnly: editor.readOnly
    readonly property alias editor: editor
    // function(event): bool. Sees every key first; true means it was used.
    property var keyHandler: null
    // A small page in the browser: the sheet alone, from its top edge, in plain daylight.
    property bool thumbnail: false
    property real seed: 1
    // One of templates/*.json. What it leaves out comes from the theme and settings.json.
    property var template: ({})
    // The facts of a book's page, for the head of its sheet.
    property var book: null
    property date day: new Date()
    readonly property var area: template.area || {}
    readonly property var header: template.header || {}
    readonly property int marginTop: number(area.top, pt.marginTop, 0, 2000)
    readonly property int marginLeft: number(area.left, pt.marginLeft, 0, sheetWidth * 0.45)
    readonly property int marginRight: number(area.right, pt.marginRight, 0, sheetWidth * 0.45)
    readonly property int printHeight: ["calendar", "month", "project", "book"].indexOf(header.type) >= 0 ? number(header.height, 490, 100, 2000) : 0

    readonly property real sheetWidth: Math.min(number(template.paperWidth, pt.paperWidth, 400, 2400), width - 40)
    readonly property real sheetX: Math.round((width - sheetWidth) / 2)
    readonly property real typingY: thumbnail ? 24 + fontMetrics.ascent + marginTop + printHeight : height - pt.bottomGap
    // Width of one letter. Set by metrics below: bound to it, the late font load is a binding loop.
    property real advance: pt.fontPixelSize * 0.55
    readonly property int columns: Math.max(8, Math.floor((sheetWidth - marginLeft - marginRight) / advance))
    // [{ text, start }]: what each line shows, and where it starts in the text.
    readonly property var lines: wrap(text, columns)
    readonly property int caretLine: lineAt(lines, cursorPosition)
    readonly property int caretColumn: cursorPosition - lines[caretLine].start
    readonly property real caretX: sheetX + marginLeft + caretColumn * advance
    // The column Up and Down try to get back to after a short line.
    property int goalColumn: -1

    property real feed: caretLine
    property real carriage: caretX
    // Off while a note is put in, or the sheet races through all of it.
    property bool animated: true
    // The sheet pulled out over the top, in pixels.
    property real lift: 0
    // How far the sheet is let down into the machine: 0 in place, 1 out of sight.
    property real away: 0
    readonly property real paperTop: typingY - fontMetrics.ascent - marginTop - printHeight - feed * pt.lineHeight
    // From wherever its top edge is to below the screen, with room for the shadow.
    readonly property real drop: away * (height - Math.max(0, paperTop) + 40)
    property real lampLevel: pt.lampOn && !thumbnail ? pt.lampStrength : 0

    // Something on the machine moved: a Linux key code, and how loud (0 to 1).
    signal sounded(int code, real loudness)

    // The last key that went down, for its sound once the text changes.
    property int lastKey: 0
    property int lastCode: 0

    function pressed(event) {
        lastKey = event.key;
        // Wayland and X11 count from 8.
        lastCode = event.nativeScanCode - 8;
        if (event.key === Qt.Key_Shift && !event.isAutoRepeat && !readOnly)
            sounded(42, 1);
    }

    property string struckText: ""
    property int nextStrike: 0
    readonly property list<Strike> strikes: [Strike {}, Strike {}, Strike {}, Strike {}]

    component Strike: QtObject {
        id: strike

        property int column: 0
        property int line: 0
        property real heat: 0
        readonly property vector4d uniform: Qt.vector4d(column, line, heat, 0)
        readonly property NumberAnimation settle: NumberAnimation {
            target: strike
            property: "heat"
            from: 1
            to: 0
            duration: rootPlatenView.pt.strikeDuration
            easing.type: Easing.InOutQuad
        }
    }

    // What the machine does for this change. Pasting and undoing are not typing.
    function noise(before, at, single) {
        if (single && text.charAt(at) === "\n") {
            sounded(28, 1);
        } else if (single) {
            sounded(text.charAt(at) === " " ? 57 : lastCode, 1);
            // Over the edge: the carriage goes back by itself, a little further away.
            if (at === text.length - 1 && wrap(text, columns).length > wrap(before, columns).length)
                sounded(28, 0.5);
        } else if (lastKey === Qt.Key_Tab && text.length > before.length) {
            sounded(57, 1);
        } else if ((lastKey === Qt.Key_Backspace || lastKey === Qt.Key_Delete) && text.length < before.length) {
            sounded(14, 1);
        }
        // A key makes one noise; what changes the text next may not be a key.
        lastKey = 0;
    }

    // Only a single typed letter strikes: not a space, a deletion, a paste or a loaded note.
    function typed() {
        if (text === struckText)
            return;
        const before = struckText;
        const at = editor.cursorPosition - 1;
        const single = text.length === struckText.length + 1 && at >= 0 && text.slice(0, at) + text.slice(at + 1) === struckText;

        struckText = text;
        noise(before, at, single);
        if (single && pt.strike && text.charAt(at).trim().length > 0)
            hit(at);
    }

    function hit(at) {
        // Not the lines property: it may not have caught up with the text yet.
        const current = wrap(text, columns);
        const strike = strikes[nextStrike];

        nextStrike = (nextStrike + 1) % strikes.length;
        strike.line = lineAt(current, at);
        strike.column = at - current[strike.line].start;
        strike.settle.restart();
    }

    function load(content) {
        animated = false;
        struckText = content;
        editor.text = content;
        editor.cursorPosition = editor.length;
        goalColumn = -1;
        lift = 0;
        animated = true;
    }

    // To the end of the line that reads like this one, brackets and stars aside.
    function goTo(line) {
        const wanted = Words.fold(line);
        let start = 0;

        for (const own of text.split("\n")) {
            if (Words.fold(own) === wanted) {
                animated = false;
                editor.cursorPosition = start + own.length;
                animated = true;
                return;
            }
            start += own.length + 1;
        }
    }

    // In an interview the machine's questions are on the red half of the ribbon.
    property string questionMark: ""

    function isQuestion(line): bool {
        const row = questionMark.length > 0 ? lines[line] : undefined;

        return row !== undefined && text.startsWith(questionMark, text.lastIndexOf("\n", row.start - 1) + 1);
    }

    function eject() {
        ejectAnimation.start();
    }

    function lineAt(rows, position): int {
        let low = 0;
        let high = rows.length - 1;

        while (low < high) {
            const middle = Math.ceil((low + high) / 2);

            if (rows[middle].start <= position)
                low = middle;
            else
                high = middle - 1;
        }
        return low;
    }

    function moveTo(position, selecting) {
        if (selecting)
            editor.moveCursorSelection(position, TextEdit.SelectCharacters);
        else
            editor.cursorPosition = position;
    }

    function moveLines(count, selecting) {
        const goal = goalColumn >= 0 ? goalColumn : caretColumn;
        const target = caretLine + count;

        if (target < 0)
            moveTo(0, selecting);
        else if (target >= lines.length)
            moveTo(text.length, selecting);
        else
            moveTo(lines[target].start + Math.min(goal, lines[target].text.length), selecting);
        goalColumn = goal;
    }

    // The keys that depend on how this page wraps. Qt's editor does the rest: words,
    // selection, undo, clipboard.
    function pageKey(event): bool {
        const selecting = (event.modifiers & Qt.ShiftModifier) !== 0;

        if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
            return false;
        switch (event.key) {
        case Qt.Key_Up:
            moveLines(-1, selecting);
            return true;
        case Qt.Key_Down:
            moveLines(1, selecting);
            return true;
        case Qt.Key_PageUp:
            moveLines(-10, selecting);
            return true;
        case Qt.Key_PageDown:
            moveLines(10, selecting);
            return true;
        case Qt.Key_Home:
            moveTo(lines[caretLine].start, selecting);
            return true;
        case Qt.Key_End:
            moveTo(lines[caretLine].start + lines[caretLine].text.length, selecting);
            return true;
        case Qt.Key_Tab:
            if (!editor.readOnly)
                editor.insert(editor.cursorPosition, "    ");
            return true;
        }
        return false;
    }

    NumberAnimation {
        id: ejectAnimation

        target: rootPlatenView
        property: "lift"
        to: rootPlatenView.height
        duration: rootPlatenView.pt.ejectDuration
        easing.type: Easing.InQuad
    }

    Behavior on feed {
        enabled: rootPlatenView.animated

        NumberAnimation {
            duration: rootPlatenView.pt.feedDuration
            easing.type: Easing.OutBack
            easing.overshoot: 1.2
        }
    }
    Behavior on carriage {
        enabled: rootPlatenView.animated

        NumberAnimation {
            duration: rootPlatenView.pt.carriageDuration
            easing.type: Easing.OutQuad
        }
    }
    Behavior on lampLevel {
        NumberAnimation {
            duration: rootPlatenView.pt.lampFadeDuration
        }
    }

    // A hand-edited number: the wrong type gets the fallback, the wrong size the nearest limit.
    function number(value, fallback, lowest, highest): real {
        return typeof value === "number" && isFinite(value) ? Math.max(lowest, Math.min(highest, value)) : fallback;
    }

    function wrap(source, limit) {
        const result = [];
        let start = 0;

        for (const paragraph of source.split("\n")) {
            let rest = paragraph;

            while (rest.length > limit) {
                const space = rest.lastIndexOf(" ", limit);
                const cut = space > 0 ? space : limit;
                const used = space > 0 ? cut + 1 : cut;

                result.push({ text: rest.slice(0, cut), start: start });
                rest = rest.slice(used);
                start += used;
            }
            result.push({ text: rest, start: start });
            start += rest.length + 1;
        }
        return result;
    }

    // Takes the keys and owns the text; what it would draw is never seen.
    TextEdit {
        id: editor

        width: rootPlatenView.sheetWidth
        opacity: 0
        focus: !rootPlatenView.thumbnail
        enabled: !rootPlatenView.thumbnail
        textFormat: TextEdit.PlainText
        persistentSelection: true

        onTextChanged: rootPlatenView.typed()
        onCursorPositionChanged: rootPlatenView.goalColumn = -1
        Keys.priority: Keys.BeforeItem
        Keys.onPressed: event => {
            rootPlatenView.pressed(event);
            event.accepted = (rootPlatenView.keyHandler && rootPlatenView.keyHandler(event)) || rootPlatenView.pageKey(event);
        }
    }

    TextMetrics {
        id: metrics

        font.family: rootPlatenView.pt.fontFamily
        font.pixelSize: rootPlatenView.pt.fontPixelSize
        text: "m".repeat(50)

        onMetricsChanged: rootPlatenView.advance = advanceWidth / text.length
        Component.onCompleted: rootPlatenView.advance = advanceWidth / text.length
    }

    FontMetrics {
        id: fontMetrics

        font: metrics.font
    }

    Rectangle {
        anchors.fill: parent
        visible: !rootPlatenView.thumbnail
        gradient: Gradient {
            orientation: Gradient.Horizontal

            GradientStop { position: 0; color: rootPlatenView.pt.scrimEdgeColor }
            GradientStop { position: 0.5; color: rootPlatenView.pt.scrimColor }
            GradientStop { position: 1; color: rootPlatenView.pt.scrimEdgeColor }
        }
    }

    // Printed under the light, so the lamp shines on this ink too.
    component Pass: ShaderEffectSource {
        id: pass

        required property bool spot

        width: rootPlatenView.sheetWidth
        height: Math.max(1, rootPlatenView.printHeight)
        visible: false
        mipmap: rootPlatenView.thumbnail
        live: rootPlatenView.printHeight > 0
        sourceItem: Item {
            width: pass.width
            height: pass.height

            Loader {
                anchors.fill: parent
                active: rootPlatenView.printHeight > 0
                sourceComponent: ({ month: pass.monthPrint, project: pass.projectPrint, book: pass.bookPrint })[rootPlatenView.header.type] || pass.dayPrint
            }
        }

        readonly property real side: rootPlatenView.number(rootPlatenView.header.margin, rootPlatenView.marginLeft, 0, rootPlatenView.sheetWidth * 0.3)
        readonly property Component dayPrint: Component {
            PlatenCalendarPrint {
                pt: rootPlatenView.pt
                day: rootPlatenView.day
                spot: pass.spot
                side: pass.side
            }
        }
        readonly property Component projectPrint: Component {
            PlatenProjectPrint {
                pt: rootPlatenView.pt
                day: rootPlatenView.day
                spot: pass.spot
                side: pass.side
                template: rootPlatenView.template
            }
        }
        readonly property Component bookPrint: Component {
            PlatenBookPrint {
                pt: rootPlatenView.pt
                spot: pass.spot
                side: pass.side
                book: rootPlatenView.book
            }
        }
        readonly property Component monthPrint: Component {
            PlatenMonthPrint {
                pt: rootPlatenView.pt
                day: rootPlatenView.day
                spot: pass.spot
                side: pass.side
            }
        }
    }

    Pass {
        id: blackPass

        spot: false
    }
    Pass {
        id: spotPass

        spot: true
    }

    ShaderEffect {
        id: sheet

        readonly property var blackInk: blackPass
        readonly property var spotInk: spotPass
        readonly property size printSize: Qt.size(rootPlatenView.sheetWidth, rootPlatenView.printHeight)
        readonly property point misprint: rootPlatenView.pt.misprint
        readonly property color printColor: rootPlatenView.pt.printColor
        readonly property color spotColor: /^#[0-9a-fA-F]{6}$/.test(rootPlatenView.header.color) ? rootPlatenView.header.color : rootPlatenView.pt.printSpotColor
        readonly property real pad: 90
        readonly property size size: Qt.size(width, height)
        readonly property point lamp: Qt.point(rootPlatenView.carriage - x, rootPlatenView.typingY + rootPlatenView.pt.lampDrop)
        // Up the page, leaning towards the middle of it, where the words are.
        readonly property point aim: {
            const dx = (width / 2 - lamp.x) * 0.55;
            const dy = -rootPlatenView.typingY * 0.62;
            const length = Math.hypot(dx, dy);

            return Qt.point(dx / length, dy / length);
        }
        readonly property real paperTop: rootPlatenView.paperTop + rootPlatenView.drop
        readonly property real seed: rootPlatenView.seed
        readonly property real age: rootPlatenView.pt.age
        readonly property real grain: rootPlatenView.pt.grain
        readonly property real light: rootPlatenView.lampLevel
        readonly property real ambient: rootPlatenView.pt.lampAmbient
        readonly property real spread: rootPlatenView.pt.coneWidth / 2 * Math.PI / 180
        readonly property real drop: rootPlatenView.pt.lampDrop
        readonly property real reach: rootPlatenView.pt.coneLength
        // Top and bottom of the lit lines, and how strongly they are lit.
        readonly property vector3d band: Qt.vector3d(rootPlatenView.typingY - fontMetrics.ascent - (rootPlatenView.pt.litLines - 1) * rootPlatenView.pt.lineHeight, rootPlatenView.typingY + fontMetrics.descent, rootPlatenView.pt.litLines > 0 ? rootPlatenView.pt.litLinesBrightness / 100 : 0)
        readonly property color paperColor: rootPlatenView.pt.paperColor
        readonly property color stainColor: rootPlatenView.pt.stainColor
        readonly property color lampColor: rootPlatenView.pt.lampColor

        x: rootPlatenView.sheetX - pad
        y: -rootPlatenView.lift
        width: rootPlatenView.sheetWidth + 2 * pad
        height: rootPlatenView.height
        fragmentShader: "PlatenPaper.frag.qsb"
    }

    // Selected text, as if someone went over it with a red pencil.
    Repeater {
        model: editor.selectionStart === editor.selectionEnd ? 0 : rows.count

        Rectangle {
            required property int index
            readonly property int line: rows.bottomLine - index
            readonly property var row: rootPlatenView.lines[line]
            readonly property int from: row ? Math.max(0, editor.selectionStart - row.start) : 0
            readonly property int to: row ? Math.min(row.text.length, editor.selectionEnd - row.start) : -1

            x: rootPlatenView.sheetX + rootPlatenView.marginLeft + from * rootPlatenView.advance
            y: rootPlatenView.typingY - fontMetrics.ascent - 4 + (line - rootPlatenView.feed) * rootPlatenView.pt.lineHeight + rootPlatenView.drop - rootPlatenView.lift
            // A selected empty line still shows a stub.
            width: Math.max(to - from, 0.4) * rootPlatenView.advance
            height: rootPlatenView.pt.lineHeight - 4
            visible: row !== undefined && to >= from && editor.selectionEnd > row.start
            color: rootPlatenView.pt.selectionColor
        }
    }

    // A fixed pool of rows around the typing line; long notes cost nothing extra.
    Item {
        id: ink

        x: rootPlatenView.sheetX
        y: -rootPlatenView.lift
        width: rootPlatenView.sheetWidth
        height: rootPlatenView.height
        layer.enabled: true
        layer.mipmap: rootPlatenView.thumbnail
        layer.effect: ShaderEffect {
            readonly property real wear: rootPlatenView.pt.inkWear
            readonly property size size: Qt.size(width, height)
            readonly property real feed: rootPlatenView.feed * rootPlatenView.pt.lineHeight - rootPlatenView.drop
            readonly property real seed: rootPlatenView.seed
            // The grid the letters sit on, so the shader can knock each one crooked.
            readonly property size cell: Qt.size(rootPlatenView.advance, rootPlatenView.pt.lineHeight)
            readonly property point origin: Qt.point(rootPlatenView.marginLeft, rootPlatenView.typingY)
            readonly property real shift: rootPlatenView.pt.glyphShift
            readonly property real tilt: rootPlatenView.pt.glyphTilt * Math.PI / 180
            readonly property real swell: rootPlatenView.pt.strikeScale
            readonly property vector4d strike0: rootPlatenView.strikes[0].uniform
            readonly property vector4d strike1: rootPlatenView.strikes[1].uniform
            readonly property vector4d strike2: rootPlatenView.strikes[2].uniform
            readonly property vector4d strike3: rootPlatenView.strikes[3].uniform

            // The paper's lamp. That item starts further left, by the room for its shadow.
            readonly property point lamp: Qt.point(sheet.lamp.x - sheet.pad, sheet.lamp.y)
            readonly property point aim: sheet.aim
            readonly property real light: sheet.light
            readonly property real ambient: sheet.ambient
            readonly property real spread: sheet.spread
            readonly property real reach: sheet.reach
            readonly property real drop: sheet.drop
            readonly property vector3d band: sheet.band
            readonly property color lampColor: sheet.lampColor

            fragmentShader: "PlatenInk.frag.qsb"
        }

        Repeater {
            id: rows

            // Rolled back, the sheet shows lines under the typing line too.
            // Let down, it shows earlier lines at the top of the screen.
            readonly property int bottomLine: rootPlatenView.caretLine + below - Math.floor(rootPlatenView.drop / rootPlatenView.pt.lineHeight)
            readonly property int below: Math.ceil((rootPlatenView.height - rootPlatenView.typingY) / rootPlatenView.pt.lineHeight) + 1

            model: Math.max(0, Math.ceil(rootPlatenView.typingY / rootPlatenView.pt.lineHeight) + 1 + below)

            Text {
                required property int index
                readonly property int line: rows.bottomLine - index

                x: rootPlatenView.marginLeft
                y: rootPlatenView.typingY - baselineOffset + (line - rootPlatenView.feed) * rootPlatenView.pt.lineHeight + rootPlatenView.drop
                // One letter, one cell: a pasted tab counts as one space here.
                text: rootPlatenView.lines[line] ? rootPlatenView.lines[line].text.replace(/\t/g, " ") : ""
                textFormat: Text.PlainText
                renderType: Text.CurveRendering
                color: rootPlatenView.isQuestion(line) ? rootPlatenView.pt.questionColor : rootPlatenView.pt.inkColor
                font: metrics.font
            }
        }
    }

    ShaderEffect {
        readonly property size size: Qt.size(width, height)
        readonly property real unit: rootPlatenView.advance / 28.6 * rootPlatenView.pt.guideSize / 100
        readonly property point origin: Qt.point(width / 2, 0)
        readonly property real age: rootPlatenView.pt.age
        readonly property real light: rootPlatenView.lampLevel
        readonly property real glint: Math.max(...rootPlatenView.strikes.map(strike => strike.heat))
        readonly property color steel: rootPlatenView.pt.guideColor

        x: rootPlatenView.carriage + rootPlatenView.advance / 2 - width / 2
        y: rootPlatenView.typingY
        width: 420 * unit
        height: rootPlatenView.height - y
        visible: rootPlatenView.pt.guide && !rootPlatenView.thumbnail
        opacity: rootPlatenView.pt.guideOpacity / 100
        fragmentShader: "PlatenGuide.frag.qsb"
    }

    Rectangle {
        id: caret

        x: rootPlatenView.carriage
        y: rootPlatenView.typingY + 5
        width: rootPlatenView.advance
        height: 3
        radius: 1
        color: rootPlatenView.pt.caretColor
        visible: rootPlatenView.pt.caret && !rootPlatenView.thumbnail
    }

    MouseArea {
        anchors.fill: parent
        enabled: !rootPlatenView.thumbnail
        cursorShape: Qt.IBeamCursor

        onPressed: mouse => {
            const line = Math.max(0, Math.min(rootPlatenView.lines.length - 1, rootPlatenView.caretLine + Math.ceil((mouse.y - rootPlatenView.typingY - 8) / rootPlatenView.pt.lineHeight)));
            const row = rootPlatenView.lines[line];
            const column = Math.round((mouse.x - rootPlatenView.sheetX - rootPlatenView.marginLeft) / rootPlatenView.advance);

            rootPlatenView.moveTo(row.start + Math.max(0, Math.min(row.text.length, column)), (mouse.modifiers & Qt.ShiftModifier) !== 0);
        }
    }
}
