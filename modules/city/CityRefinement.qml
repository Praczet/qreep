import QtQuick

// The work of the clerk: numbers that are afraid of the mouse. A few of them tremble when
// it comes near; those are put into bins. What it was for, nobody says: there is only a
// reward to take, a light. Whoever takes it has reported the building: its windows get the
// colours of who lives there, and the report is shown.
CityCard {
    id: rootCityRefinement

    // CityDesk: people, houses, voice, busy, openNumbers(), openHouse(), run(), runFile().
    required property QtObject desk
    readonly property var voice: desk.voice?.refinement ?? {}
    readonly property var bins: voice.bins ?? ["1", "2", "3", "4"]

    // The building whose file this is, or null before the city told of any.
    property var house: null
    property bool started: false
    // The home that is watched, "b48-11-0": a rebel, whatever the dice say.
    property string wanted
    // What the file is for: its homes by loyalty, fanatics first. Known when it is reported.
    property var counts: [0, 0, 0, 0, 0]
    // The building whose light was asked for, until it is on, and whether it came on.
    property var reporting: null
    property bool reported: false
    property string thanks
    // The number of the building somebody asked for, "20", until its file is open.
    property string target
    // The cell under the mouse, or the one the arrow keys went to.
    property int cell: 0
    property point look: Qt.point(-1000, -1000)
    property bool byKeys: false
    // The group on its way to a bin, and how far it is.
    property int flying: -1
    property real flight: 0
    property int beat: 0
    property string remark
    readonly property int step: 40
    readonly property bool full: numbers.done && flying < 0

    // Something in the city has changed.
    signal happened

    channel: 3
    color: ct.consoleColor
    focus: true

    CityNumbers {
        id: numbers
    }

    CityConsoleText {
        id: grammar
    }

    component Words: Text {
        color: rootCityRefinement.ct.textColor
        textFormat: Text.PlainText
        font.family: rootCityRefinement.ct.fontFamily
        font.pixelSize: rootCityRefinement.ct.bodyPixelSize
    }

    // They never hold quite still.
    Timer {
        interval: 50
        repeat: true
        running: rootCityRefinement.visible && !rootCityRefinement.full
        onTriggered: rootCityRefinement.beat++
    }

    Keys.onPressed: event => {
        if (event.modifiers & Qt.ControlModifier)
            return;
        event.accepted = true;
        switch (event.key) {
        case Qt.Key_Left:
            walk(-1, 0);
            break;
        case Qt.Key_Right:
            walk(1, 0);
            break;
        case Qt.Key_Up:
            walk(0, -1);
            break;
        case Qt.Key_Down:
            walk(0, 1);
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            if (event.isAutoRepeat)
                break;
            if (full)
                next();
            else
                pick(cell);
            break;
        case Qt.Key_R:
            if (full && !event.isAutoRepeat)
                again();
            break;
        case Qt.Key_Space:
            if (full && !event.isAutoRepeat)
                award();
            break;
        default:
            event.accepted = false;
        }
    }

    Words {
        x: rootCityRefinement.ct.padding
        y: 26
        text: rootCityRefinement.voice.title ?? "REFINEMENT"
        font.pixelSize: rootCityRefinement.ct.consolePixelSize
        font.letterSpacing: 2
        opacity: 0.75
    }

    Words {
        anchors.right: parent.right
        anchors.rightMargin: rootCityRefinement.ct.padding
        y: 26
        text: "CH 03"
        font.pixelSize: rootCityRefinement.ct.consolePixelSize
        opacity: 0.75
    }

    Rectangle {
        id: rule

        x: rootCityRefinement.ct.padding
        y: 58
        width: parent.width - 2 * x
        height: 1
        color: rootCityRefinement.ct.borderColor
    }

    Words {
        id: heading

        anchors.left: rule.left
        anchors.top: rule.bottom
        anchors.topMargin: 14
        text: rootCityRefinement.house ? "Building " + rootCityRefinement.numberOf(rootCityRefinement.house) : "…"
        font.pixelSize: rootCityRefinement.ct.titlePixelSize + 4
        font.weight: Font.Light
    }

    Words {
        anchors.right: rule.right
        anchors.baseline: heading.baseline
        text: Math.round(100 * numbers.found / numbers.total) + "% " + (rootCityRefinement.voice.refined ?? "refined")
        color: rootCityRefinement.ct.accentColor
        font.pixelSize: rootCityRefinement.ct.titlePixelSize
    }

    Item {
        id: wall

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: heading.bottom
        anchors.topMargin: 18
        width: numbers.columns * rootCityRefinement.step
        height: numbers.rows * rootCityRefinement.step
        // Smaller windows get a smaller wall.
        scale: Math.min(1, (parent.width - 40) / width, (boxes.y - y - 10) / height)
        transformOrigin: Item.Top

        Repeater {
            model: rootCityRefinement.started ? numbers.columns * numbers.rows : 0

            Text {
                id: digit

                required property int index
                readonly property int group: numbers.groups[index]
                readonly property bool leaves: group >= 0 && group === rootCityRefinement.flying
                readonly property real homeX: (index % numbers.columns + 0.5) * rootCityRefinement.step
                readonly property real homeY: (Math.floor(index / numbers.columns) + 0.5) * rootCityRefinement.step
                // From the mouse, and how near it is: 0 far, 1 here.
                readonly property real awayX: homeX - rootCityRefinement.look.x
                readonly property real awayY: homeY - rootCityRefinement.look.y
                readonly property real away: Math.max(1, Math.hypot(awayX, awayY))
                readonly property real near: Math.max(0, 1 - away / 150)
                readonly property real fear: group >= 0 ? near : 0
                readonly property real shake: fear > 0 ? 5 * fear : 1.4
                readonly property real pace: fear > 0 ? 1.9 : 0.09
                // Pushed aside, except the one that is pointed at.
                readonly property real push: 15 * near * Math.min(1, away / 40)
                readonly property real wanderX: homeX + awayX / away * push + shake * Math.sin(rootCityRefinement.beat * pace + index * 1.7)
                readonly property real wanderY: homeY + awayY / away * push + shake * Math.cos(rootCityRefinement.beat * pace * 0.8 + index * 2.3)
                readonly property point goal: leaves ? wall.mapFromItem(boxes, boxes.width / numbers.bins * (numbers.bound[group] + 0.5), 20) : Qt.point(0, 0)
                readonly property real gone: leaves ? rootCityRefinement.flight : 0

                x: wanderX + (goal.x - wanderX) * gone - width / 2
                y: wanderY + (goal.y - wanderY) * gone - height / 2
                scale: (1 + 0.55 * near + 0.35 * fear) * (1 - 0.7 * gone)
                opacity: (0.55 + 0.45 * near) * (1 - 0.6 * gone)
                text: numbers.digits[index] ?? ""
                color: fear > 0.25 || leaves ? rootCityRefinement.ct.accentColor : rootCityRefinement.ct.textColor
                font.family: "monospace"
                font.pixelSize: 19
            }
        }

        Rectangle {
            visible: rootCityRefinement.byKeys && !rootCityRefinement.full
            x: (rootCityRefinement.cell % numbers.columns) * rootCityRefinement.step + 2
            y: Math.floor(rootCityRefinement.cell / numbers.columns) * rootCityRefinement.step + 2
            width: rootCityRefinement.step - 4
            height: width
            radius: 6
            color: "transparent"
            border.width: 1
            border.color: rootCityRefinement.ct.accentColor
        }

        opacity: rootCityRefinement.full ? 0.08 : 1

        Behavior on opacity {
            NumberAnimation {
                duration: 700
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            enabled: !rootCityRefinement.full
            onPositionChanged: mouse => rootCityRefinement.point(mouse.x, mouse.y)
            onExited: {
                if (!rootCityRefinement.byKeys)
                    rootCityRefinement.look = Qt.point(-1000, -1000);
            }
            onClicked: mouse => {
                rootCityRefinement.point(mouse.x, mouse.y);
                rootCityRefinement.pick(rootCityRefinement.cell);
            }
        }
    }

    // What it was all about.
    Column {
        anchors.centerIn: wall
        width: 760
        spacing: 18
        visible: opacity > 0
        opacity: rootCityRefinement.full ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 900
            }
        }

        CityLogo {
            anchors.horizontalCenter: parent.horizontalCenter
            size: 84
            tone: rootCityRefinement.ct.textColor
        }

        Words {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: rootCityRefinement.reported ? rootCityRefinement.verdict("verdict") : rootCityRefinement.voice.complete ?? "The file is complete."
            color: rootCityRefinement.ct.accentColor
            font.pixelSize: rootCityRefinement.ct.titlePixelSize + 8
            font.weight: Font.Light
        }

        CityLoyalty {
            visible: rootCityRefinement.reported
            width: parent.width
            ct: rootCityRefinement.ct
            counts: rootCityRefinement.counts
            colors: numbers.colors
            levels: rootCityRefinement.voice.levels ?? []
            grown: rootCityRefinement.reported ? 1 : 0

            Behavior on grown {
                NumberAnimation {
                    duration: 1400
                    easing.type: Easing.OutCubic
                }
            }
        }

        Words {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: rootCityRefinement.reported ? rootCityRefinement.verdict(rootCityRefinement.counts[4] > 0 ? "rebels" : "noRebels") : rootCityRefinement.thanks
            font.pixelSize: rootCityRefinement.ct.titlePixelSize - 2
            font.weight: Font.Light
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 16

            Repeater {
                model: [rootCityRefinement.voice.next ?? "Next file"].concat(rootCityRefinement.reported ? [] : rootCityRefinement.voice.award ?? "Take the reward")

                Rectangle {
                    id: button

                    required property int index
                    required property string modelData

                    width: 300
                    height: 46
                    radius: 12
                    color: Qt.alpha(rootCityRefinement.ct.accentColor, area.containsMouse ? 0.28 : 0.1)
                    border.width: 1
                    border.color: Qt.alpha(rootCityRefinement.ct.accentColor, 0.5)

                    Words {
                        anchors.centerIn: parent
                        text: button.modelData
                    }

                    MouseArea {
                        id: area

                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: button.index === 0 ? rootCityRefinement.next() : rootCityRefinement.award()
                    }
                }
            }
        }
    }

    Row {
        id: boxes

        anchors.left: rule.left
        anchors.right: rule.right
        anchors.bottom: note.top
        anchors.bottomMargin: 14

        Repeater {
            model: numbers.bins

            Item {
                id: bin

                required property int index
                readonly property real share: numbers.sorted[index] * numbers.bins / numbers.total

                width: boxes.width / numbers.bins
                height: 62

                Rectangle {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    radius: 10
                    color: rootCityRefinement.ct.trackColor
                    border.width: 1
                    border.color: rootCityRefinement.ct.borderColor

                    Rectangle {
                        width: parent.width * Math.min(1, bin.share)
                        height: parent.height
                        radius: parent.radius
                        color: Qt.alpha(rootCityRefinement.ct.accentColor, 0.24)

                        Behavior on width {
                            NumberAnimation {
                                duration: 400
                                easing.type: Easing.OutCubic
                            }
                        }
                    }

                    Words {
                        anchors.left: parent.left
                        anchors.leftMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: rootCityRefinement.bins[bin.index] ?? ""
                        font.letterSpacing: 1
                    }

                    Words {
                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: Math.round(100 * bin.share) + "%"
                        color: rootCityRefinement.ct.dimColor
                    }
                }
            }
        }
    }

    Words {
        id: note

        anchors.left: rule.left
        anchors.right: rule.right
        anchors.bottom: hints.top
        anchors.bottomMargin: 12
        horizontalAlignment: Text.AlignHCenter
        text: rootCityRefinement.remark.length > 0 ? rootCityRefinement.remark : " "
        color: rootCityRefinement.ct.accentColor
        elide: Text.ElideRight
    }

    Words {
        id: hints

        anchors.left: rule.left
        anchors.right: rule.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        text: (rootCityRefinement.full ? "Enter next file   R the same building again" + (rootCityRefinement.reported ? "" : "   Space take the reward") : "Mouse or arrows look   Click or Enter sort the frightened") + "   Ctrl+K terminal   Ctrl+D drawers   Esc back to the page"
        color: rootCityRefinement.ct.faintColor
        font.pixelSize: rootCityRefinement.ct.bodyPixelSize - 1
        elide: Text.ElideRight
    }

    NumberAnimation {
        id: flyer

        target: rootCityRefinement
        property: "flight"
        from: 0
        to: 1
        duration: 620
        easing.type: Easing.InCubic
        onFinished: {
            const group = rootCityRefinement.flying;

            rootCityRefinement.flying = -1;
            rootCityRefinement.flight = 0;
            numbers.take(group);
            rootCityRefinement.remark = numbers.done ? "" : rootCityRefinement.say("sorted");
        }
    }

    Connections {
        target: rootCityRefinement.desk

        function onPeopleChanged() {
            rootCityRefinement.open();
        }

        function onFinished(exitCode, stdout, stderr, stopped) {
            if (rootCityRefinement.desk.asker !== "refinement")
                return;
            const mine = rootCityRefinement.reporting !== null;

            // Another file may be open by now: its report is not this one.
            rootCityRefinement.reporting = null;
            if (exitCode === 0)
                rootCityRefinement.happened();
            if (!mine)
                return;
            rootCityRefinement.reported = exitCode === 0;
            rootCityRefinement.remark = exitCode === 0 ? "" : grammar.complaint(stderr, stdout).join(" ");
        }
    }

    // `asked`: the number of a building, or "" to go on.
    function begin(asked) {
        target = asked ?? "";
        forceActiveFocus();
        desk.openNumbers();
        open();
        // The drawers forget the houses that were asked for.
        if (house && !desk.houses[house.name])
            desk.openHouse(house.name);
    }

    // The first file, once there is a building for it. Work that was begun stays, unless
    // another building was asked for.
    function open() {
        const houses = desk.people?.buildings ?? [];

        if (target.length > 0 && houses.length > 0) {
            const found = houses.find(one => numberOf(one) === Number(target));
            const asked = target;

            target = "";
            if (found && numbers.visible(found)) {
                file(found);
                return;
            }
            if (!house)
                next();
            remark = (found ? voice.hidden ?? "Building {number} cannot be seen." : voice.nowhere ?? "There is no building {number}.").replace("{number}", asked);
        } else if (!started || !house) {
            next();
        }
    }

    function numberOf(one) {
        return Number(String(one.name).replace(/^\D+/, ""));
    }

    function next() {
        const houses = desk.people?.buildings ?? [];
        const others = houses.filter(one => numbers.clear(one) && one.name !== house?.name);

        file(others.length > 0 ? others[Math.floor(Math.random() * others.length)] : houses.find(one => numbers.visible(one)) ?? null);
    }

    function again() {
        file(house);
    }

    // A new test of this building: other numbers, and another result.
    function file(one) {
        flyer.stop();
        flying = -1;
        flight = 0;
        house = one;
        reporting = null;
        reported = false;
        thanks = say("thanks").replace("{house}", one ? "Building " + numberOf(one) : "the building");
        counts = [0, 0, 0, 0, 0];
        if (one)
            desk.openHouse(one.name);
        numbers.start(Math.random() * 2147483646);
        started = true;
        remark = say("start");
    }

    function say(kind) {
        const list = voice[kind] ?? [];

        return list.length > 0 ? list[Math.floor(Math.random() * list.length)] : "";
    }

    function verdict(kind) {
        const homes = counts.reduce((sum, count) => sum + count, 0);
        const obedient = homes > 0 ? Math.round(100 * (homes - counts[3] - counts[4]) / homes) : 0;
        const line = (counts[4] === 1 ? voice[kind + "One"] : "") || voice[kind] || "";

        return line.replace("{house}", heading.text).replace("{obedient}", String(obedient)).replace("{rebels}", String(counts[4]));
    }

    function point(x, y) {
        byKeys = false;
        look = Qt.point(x, y);
        cell = Math.max(0, Math.min(numbers.columns - 1, Math.floor(x / step))) + numbers.columns * Math.max(0, Math.min(numbers.rows - 1, Math.floor(y / step)));
    }

    function walk(dx, dy) {
        if (full)
            return;
        const x = Math.max(0, Math.min(numbers.columns - 1, cell % numbers.columns + dx));
        const y = Math.max(0, Math.min(numbers.rows - 1, Math.floor(cell / numbers.columns) + dy));

        byKeys = true;
        cell = y * numbers.columns + x;
        look = Qt.point((x + 0.5) * step, (y + 0.5) * step);
    }

    function pick(at) {
        if (flying >= 0 || full)
            return;
        // They run a little: a neighbour of the one that is meant will do.
        const near = [at].concat(numbers.around(at)).find(one => numbers.groups[one] >= 0);

        if (near === undefined) {
            remark = say("calm");
            return;
        }
        flying = numbers.groups[near];
        flyer.restart();
    }

    // The reward is a light, and the report on the building: every window in the colour of
    // who lives there. What it says is shown when the light is on and not before. A
    // wildpaper that has no light for one building gives one to the whole city.
    function award() {
        if (!full || reported || reporting || !house)
            return;
        if (desk.busy) {
            remark = desk.voice?.busy ?? "The clerk is busy.";
            return;
        }
        const addresses = desk.houses[house.name]?.addresses ?? [];
        const light = grammar.find(desk.commands, [{ text: "light", quoted: false }]);
        const one = addresses.length > 0 && light && grammar.flagOf(light.command, "--file");
        const found = one ? light : grammar.find(desk.commands, [{ text: "ambience", quoted: false }]);

        if (!found) {
            remark = desk.error || "wildpaper has no command for a light.";
            return;
        }
        const levels = numbers.loyalty(Math.random() * 2147483646, addresses.length || house.homes, addresses.indexOf(wanted));
        const file = house.name + ".json";
        const words = one ? ["--file", desk.pathOf(file)] : ["5m"];
        const argv = grammar.argv(found.command, words.map(text => ({ text: text, quoted: false })), desk.voice?.signature ?? "");

        counts = numbers.tally(levels);
        reporting = house;
        remark = voice.awarding ?? "";
        if (one)
            desk.runFile(file, numbers.light(house, addresses, levels), argv, "refinement");
        else
            desk.run(argv, "refinement");
    }
}
