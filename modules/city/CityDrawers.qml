import QtQuick

// The clerk's drawers: folders in columns, and the file of what is chosen. The accidents of
// the next days, which are planned; the residents, who are not asked; and the truth.
CityCard {
    id: rootCityDrawers

    // CityDesk: planned, people, houses, slogans, voice, busy, openDrawers(), openHouse(), run().
    required property QtObject desk
    // CityText
    required property QtObject words
    property var report: null
    property date now
    readonly property var voice: desk.voice?.drawers ?? {}

    // The key of the chosen folder in each column, and the column one is in.
    property var path: ["incidents"]
    property int depth: 0
    readonly property var columns: content.open(content.drawers(desk, report, now), path)
    // The last column's choice: a file, or a folder with nothing in it.
    readonly property var chosen: columns[columns.length - 1].folders[columns[columns.length - 1].index]
    readonly property var file: chosen.file ?? null
    readonly property string needed: chosen.needs && !desk.houses[chosen.needs] && desk.people ? chosen.needs : ""
    // On the button of the file.
    readonly property bool onButton: file !== null && file.action !== null && depth === columns.length
    property var outcome: null

    // Something in the city has changed.
    signal happened

    channel: 2
    color: ct.consoleColor
    focus: true

    CityDrawersText {
        id: content
        words: rootCityDrawers.words
    }

    CityConsoleText {
        id: grammar
    }

    component Words: Text {
        color: rootCityDrawers.ct.textColor
        textFormat: Text.PlainText
        font.family: rootCityDrawers.ct.fontFamily
        font.pixelSize: rootCityDrawers.ct.bodyPixelSize
        elide: Text.ElideRight
    }

    // Not for every building one only passes.
    onNeededChanged: {
        if (needed.length > 0)
            settle.restart();
    }

    Timer {
        id: settle

        interval: 220
        onTriggered: {
            if (rootCityDrawers.needed.length > 0)
                rootCityDrawers.desk.openHouse(rootCityDrawers.needed);
        }
    }

    Keys.onPressed: event => {
        // Ctrl belongs to the page.
        if (event.modifiers & Qt.ControlModifier)
            return;
        event.accepted = true;
        switch (event.key) {
        case Qt.Key_Up:
            step(-1);
            break;
        case Qt.Key_Down:
            step(1);
            break;
        case Qt.Key_PageUp:
            step(-10);
            break;
        case Qt.Key_PageDown:
            step(10);
            break;
        case Qt.Key_Home:
            step(-10000);
            break;
        case Qt.Key_End:
            step(10000);
            break;
        case Qt.Key_Left:
        case Qt.Key_Backspace:
            depth = Math.max(0, depth - 1);
            break;
        case Qt.Key_Right:
            enter(false);
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            // A key held down opens, but does not decide.
            enter(!event.isAutoRepeat);
            break;
        default:
            event.accepted = false;
        }
    }

    Words {
        x: rootCityDrawers.ct.padding
        y: 26
        text: rootCityDrawers.voice.title ?? "THE DRAWERS"
        font.pixelSize: rootCityDrawers.ct.consolePixelSize
        font.letterSpacing: 2
        opacity: 0.75
    }

    Words {
        anchors.right: parent.right
        anchors.rightMargin: rootCityDrawers.ct.padding
        y: 26
        text: "CH 02"
        font.pixelSize: rootCityDrawers.ct.consolePixelSize
        opacity: 0.75
    }

    Rectangle {
        id: rule

        x: rootCityDrawers.ct.padding
        y: 58
        width: parent.width - 2 * x
        height: 1
        color: rootCityDrawers.ct.borderColor
    }

    Row {
        id: shelves

        readonly property real share: (width - 3 * spacing) / 12

        anchors.left: rule.left
        anchors.right: rule.right
        anchors.top: rule.bottom
        anchors.bottom: hints.top
        anchors.topMargin: 24
        anchors.bottomMargin: 18
        spacing: 24

        // The cabinet itself. An open drawer comes out towards the reader: it is larger,
        // throws a shadow, and shows the tabs of its folders behind the front.
        Column {
            width: shelves.share * 2.4
            height: parent.height
            spacing: 18
            z: 1

            Repeater {
                model: rootCityDrawers.columns[0].folders.length

                Item {
                    id: drawer

                    required property int index
                    readonly property var folder: rootCityDrawers.columns[0].folders[index]
                    readonly property bool open: rootCityDrawers.columns[0].index === index
                    // 0 shut, 1 open.
                    property real out: open ? 1 : 0

                    width: parent.width
                    height: 168 + 34 * out

                    Behavior on out {
                        NumberAnimation {
                            duration: 340
                            easing.type: Easing.OutBack
                            easing.overshoot: 1.1
                        }
                    }

                    // The inside. Glass would show it through a shut drawer too.
                    Rectangle {
                        opacity: Math.max(0, Math.min(1, drawer.out))
                        width: parent.width
                        height: parent.height - 20
                        radius: rootCityDrawers.ct.tubeRadius
                        color: Qt.rgba(0, 0, 0, 0.34 * Math.min(1, drawer.out))
                        clip: true

                        Repeater {
                            model: 3

                            Rectangle {
                                required property int index

                                x: 20 + index * (parent.width - 40) * 0.31
                                y: 10 + index * 6 + (1 - drawer.out) * 40
                                width: (parent.width - 40) * 0.36
                                height: 60
                                radius: 6
                                color: Qt.alpha(rootCityDrawers.ct.textColor, 0.1 + 0.05 * index)
                                border.width: 1
                                border.color: Qt.alpha(rootCityDrawers.ct.textColor, 0.25)
                            }
                        }
                    }

                    Rectangle {
                        id: front

                        width: parent.width
                        height: 168
                        y: 34 * drawer.out
                        scale: 1 + 0.03 * drawer.out
                        radius: rootCityDrawers.ct.tubeRadius
                        color: rootCityDrawers.ct.crt ? Qt.tint(rootCityDrawers.ct.tubeGlassColor, drawer.open ? Qt.alpha(rootCityDrawers.ct.accentColor, 0.14) : rootCityDrawers.ct.trackColor) : drawer.open ? Qt.tint(Qt.alpha(rootCityDrawers.ct.windowColor, 0.82), Qt.alpha(rootCityDrawers.ct.accentColor, 0.12)) : rootCityDrawers.ct.trackColor
                        border.width: drawer.open && rootCityDrawers.depth === 0 ? 2 : rootCityDrawers.ct.crt ? 1 : 0
                        border.color: drawer.open ? Qt.alpha(rootCityDrawers.ct.accentColor, rootCityDrawers.depth === 0 ? 0.9 : 0.4) : rootCityDrawers.ct.borderColor

                        CityShadow {
                            z: -1
                            round: front.radius
                            lift: Math.max(0, drawer.out)
                        }

                        CityGlass {
                            anchors.fill: parent
                            visible: !rootCityDrawers.ct.crt
                            round: front.radius
                            edge: rootCityDrawers.ct.textColor
                            farEdge: rootCityDrawers.ct.accentColor
                        }

                        Column {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 34
                            width: parent.width - 24
                            spacing: 6

                            Words {
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                text: drawer.folder.label
                                font.pixelSize: rootCityDrawers.ct.titlePixelSize
                                font.letterSpacing: 1
                            }

                            Words {
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                text: drawer.folder.note
                                color: rootCityDrawers.ct.dimColor
                                font.pixelSize: rootCityDrawers.ct.smallPixelSize
                            }
                        }

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 30
                            width: 74
                            height: 12
                            radius: 6
                            color: "transparent"
                            border.width: 2
                            border.color: drawer.open ? rootCityDrawers.ct.accentColor : rootCityDrawers.ct.faintColor
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: rootCityDrawers.choose(0, drawer.index)
                    }
                }
            }
        }

        Repeater {
            model: 2

            ListView {
                id: shelf

                required property int index
                readonly property int level: index + 1
                readonly property var column: rootCityDrawers.columns[level] ?? null

                width: shelves.share * (index === 0 ? 2.5 : 2.9)
                height: shelves.height
                clip: true
                spacing: 4
                boundsBehavior: Flickable.StopAtBounds
                model: column ? column.folders.length : 0
                currentIndex: column ? column.index : -1
                highlightFollowsCurrentItem: false
                onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
                onCountChanged: positionViewAtIndex(currentIndex, ListView.Contain)

                delegate: Rectangle {
                    id: row

                    required property int index
                    readonly property var folder: shelf.column ? shelf.column.folders[index] ?? null : null
                    readonly property bool chosen: shelf.currentIndex === index
                    readonly property bool here: chosen && rootCityDrawers.depth === shelf.level

                    width: shelf.width
                    height: 40
                    radius: 10
                    color: chosen ? Qt.alpha(rootCityDrawers.ct.accentColor, here ? 0.2 : 0.09) : "transparent"
                    border.width: here ? 1 : 0
                    border.color: Qt.alpha(rootCityDrawers.ct.accentColor, 0.8)

                    Words {
                        anchors.left: parent.left
                        anchors.leftMargin: 14
                        anchors.right: note.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.folder ? row.folder.label : ""
                        color: row.chosen ? rootCityDrawers.ct.textColor : rootCityDrawers.ct.dimColor
                    }

                    Words {
                        id: note

                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, row.width * 0.6)
                        text: row.folder ? row.folder.stamp || row.folder.note : ""
                        color: row.folder && row.folder.stamp ? rootCityDrawers.ct.accentColor : rootCityDrawers.ct.faintColor
                        font.pixelSize: rootCityDrawers.ct.smallPixelSize
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: rootCityDrawers.choose(shelf.level, row.index)
                    }
                }
            }
        }

        // The file.
        Rectangle {
            id: sheet

            width: shelves.share * 4.2
            height: parent.height
            radius: rootCityDrawers.ct.tubeRadius
            color: rootCityDrawers.ct.trackColor
            border.width: rootCityDrawers.ct.crt ? 1 : 0
            border.color: rootCityDrawers.ct.borderColor
            transform: Translate {
                x: -90 * (1 - sheet.drawn)
            }
            opacity: 0.15 + 0.85 * sheet.drawn

            // How far it is out of its folder. Another file is another sheet; the same one
            // read again stays where it is.
            property real drawn: 1
            readonly property string key: rootCityDrawers.columns.map(column => column.folders[column.index].key).join("/")

            onKeyChanged: drawing.restart()

            NumberAnimation {
                id: drawing

                target: sheet
                property: "drawn"
                from: 0
                to: 1
                duration: 320
                easing.type: Easing.OutCubic
            }

            CityShadow {
                visible: !rootCityDrawers.ct.crt
                round: sheet.radius
                lift: 0.8
            }

            CityGlass {
                anchors.fill: parent
                visible: !rootCityDrawers.ct.crt
                round: sheet.radius
                edge: rootCityDrawers.ct.textColor
                farEdge: rootCityDrawers.ct.accentColor
            }

            // The light runs over the glass while it moves.
            Item {
                anchors.fill: parent
                anchors.margins: 2
                visible: !rootCityDrawers.ct.crt && drawing.running
                clip: true

                Rectangle {
                    x: -width + (parent.width + 2 * width) * sheet.drawn
                    y: -80
                    width: 110
                    height: parent.height + 160
                    rotation: 14
                    gradient: Gradient {
                        orientation: Gradient.Horizontal

                        GradientStop {
                            position: 0
                            color: "transparent"
                        }

                        GradientStop {
                            position: 0.5
                            color: Qt.alpha(rootCityDrawers.ct.textColor, 0.16)
                        }

                        GradientStop {
                            position: 1
                            color: "transparent"
                        }
                    }
                }
            }

            Words {
                visible: rootCityDrawers.file === null
                anchors.centerIn: parent
                width: parent.width - 60
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                elide: Text.ElideNone
                text: rootCityDrawers.chosen.empty || ""
                color: rootCityDrawers.ct.dimColor
            }

            Column {
                id: body

                visible: rootCityDrawers.file !== null
                x: 28
                y: 28
                width: parent.width - 56
                spacing: 16

                Words {
                    width: parent.width
                    text: rootCityDrawers.file ? rootCityDrawers.file.form : ""
                    color: rootCityDrawers.ct.faintColor
                    font.pixelSize: rootCityDrawers.ct.smallPixelSize
                    font.letterSpacing: 1
                }

                Words {
                    width: parent.width
                    text: rootCityDrawers.file ? rootCityDrawers.file.title : ""
                    font.pixelSize: rootCityDrawers.ct.titlePixelSize + 6
                    font.weight: Font.Light
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                }

                // It looks at the mouse of whoever reads this.
                Loader {
                    active: rootCityDrawers.file !== null && rootCityDrawers.file.eye === true
                    visible: active
                    width: parent.width
                    height: active ? 128 : 0

                    sourceComponent: CityEye {
                        tone: rootCityDrawers.ct.textColor
                        k: 1.2
                        gaze: rootCityDrawers.ct.gaze
                        blinkTime: 6100
                    }
                }

                // A text, as a sign.
                Loader {
                    active: rootCityDrawers.file !== null && Boolean(rootCityDrawers.file.sign)
                    visible: active
                    width: parent.width
                    height: active && item ? item.implicitHeight : 0

                    sourceComponent: CityPlacard {
                        tone: rootCityDrawers.ct.textColor
                        accent: rootCityDrawers.ct.accentColor
                        sign: rootCityDrawers.file && rootCityDrawers.file.sign || ({ lines: [] })
                        // As text, so that reading the same again does not start it over.
                        readonly property string bound: JSON.stringify(rootCityDrawers.file && rootCityDrawers.file.pages || [])
                        pages: JSON.parse(bound)
                    }
                }

                // The windows of a floor.
                Flow {
                    visible: homes.count > 0
                    width: parent.width
                    spacing: 7

                    Repeater {
                        id: homes

                        readonly property int total: rootCityDrawers.file && rootCityDrawers.file.homes || 0
                        readonly property var lit: rootCityDrawers.words.panes(total > 0 ? rootCityDrawers.file.lit / total : 0, total)

                        model: total

                        Rectangle {
                            required property int index

                            width: 20
                            height: 28
                            radius: 3
                            color: homes.lit[index] ? rootCityDrawers.ct.accentColor : rootCityDrawers.ct.trackColor
                            border.width: 1
                            border.color: rootCityDrawers.ct.borderColor
                        }
                    }
                }

                // The lights of a day. An old screen has one colour, so there they are shades.
                Column {
                    visible: lights.count > 0
                    spacing: 10

                    Repeater {
                        id: lights

                        model: rootCityDrawers.file && rootCityDrawers.file.lights || []

                        Row {
                            id: light

                            required property var modelData

                            spacing: 12

                            Rectangle {
                                visible: light.modelData.color.length > 0
                                width: 20
                                height: 20
                                radius: 10
                                color: rootCityDrawers.ct.crt ? Qt.alpha(rootCityDrawers.ct.tubeColor, content.brightness(light.modelData.color)) : light.modelData.color || "transparent"
                                border.width: 1
                                border.color: rootCityDrawers.ct.borderColor
                            }

                            Words {
                                text: light.modelData.at
                            }

                            Words {
                                width: 76
                                text: light.modelData.color
                                color: rootCityDrawers.ct.dimColor
                            }

                            Words {
                                text: light.modelData.name
                                font.italic: true
                            }
                        }
                    }
                }

                Repeater {
                    model: rootCityDrawers.file ? rootCityDrawers.file.lines : []

                    Row {
                        id: entry

                        required property var modelData

                        width: body.width

                        Words {
                            width: 96
                            text: entry.modelData.label
                            color: rootCityDrawers.ct.faintColor
                        }

                        Words {
                            width: body.width - 96
                            text: entry.modelData.value
                            wrapMode: Text.Wrap
                            elide: Text.ElideNone
                        }
                    }
                }

                Words {
                    width: parent.width
                    topPadding: 8
                    text: rootCityDrawers.file ? rootCityDrawers.file.remark : ""
                    color: rootCityDrawers.ct.accentColor
                    wrapMode: Text.Wrap
                    elide: Text.ElideNone
                    font.italic: true
                }
            }

            // The stamp, never quite straight.
            Rectangle {
                visible: rootCityDrawers.file !== null && rootCityDrawers.file.stamp.length > 0
                anchors.right: parent.right
                anchors.rightMargin: 34
                anchors.bottom: decide.top
                anchors.bottomMargin: 30
                width: stamp.implicitWidth + 28
                height: stamp.implicitHeight + 14
                rotation: -8
                radius: 6
                color: "transparent"
                border.width: 3
                border.color: stamp.color
                opacity: 0.75

                Words {
                    id: stamp

                    anchors.centerIn: parent
                    text: rootCityDrawers.file ? rootCityDrawers.file.stamp : ""
                    color: rootCityDrawers.ct.crt ? rootCityDrawers.ct.accentColor : rootCityDrawers.ct.warningColor
                    font.pixelSize: rootCityDrawers.ct.titlePixelSize + 4
                    font.weight: Font.Bold
                    font.letterSpacing: 3
                }
            }

            Column {
                id: decide

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 28
                spacing: 14

                Words {
                    visible: text.length > 0
                    width: parent.width
                    text: rootCityDrawers.outcome ? rootCityDrawers.outcome.text : ""
                    color: rootCityDrawers.outcome && rootCityDrawers.outcome.wrong ? rootCityDrawers.ct.warningColor : rootCityDrawers.ct.dimColor
                    wrapMode: Text.Wrap
                    maximumLineCount: 5
                }

                Rectangle {
                    visible: rootCityDrawers.file !== null && rootCityDrawers.file.action !== null
                    width: parent.width
                    height: 46
                    radius: 12
                    color: Qt.alpha(rootCityDrawers.ct.accentColor, rootCityDrawers.onButton ? 0.28 : button.containsMouse ? 0.16 : 0.07)
                    border.width: rootCityDrawers.onButton ? 2 : 1
                    border.color: Qt.alpha(rootCityDrawers.ct.accentColor, rootCityDrawers.onButton ? 0.95 : 0.35)

                    Words {
                        anchors.centerIn: parent
                        text: rootCityDrawers.desk.busy ? "…" : rootCityDrawers.file && rootCityDrawers.file.action ? rootCityDrawers.file.action.label : ""
                    }

                    MouseArea {
                        id: button

                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: rootCityDrawers.act()
                    }
                }
            }
        }
    }

    Words {
        id: hints

        anchors.left: rule.left
        anchors.right: rule.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        text: "↑ ↓ look   → open   ← back   " + (rootCityDrawers.onButton ? "Enter let it happen   " : "") + "Ctrl+K terminal   Ctrl+T " + (rootCityDrawers.ct.ai ? "pull the plug" : rootCityDrawers.ct.crt ? "glass" : "old screen") + "   Esc back to the page"
        color: rootCityDrawers.ct.faintColor
        font.pixelSize: rootCityDrawers.ct.bodyPixelSize - 1
    }

    Connections {
        target: rootCityDrawers.desk

        function onFinished(exitCode, stdout, stderr, stopped) {
            if (rootCityDrawers.desk.asker !== "drawers")
                return;
            const wrong = exitCode !== 0;
            const said = wrong ? grammar.complaint(stderr, stdout) : grammar.lines(stdout);
            const voice = rootCityDrawers.desk.voice;

            rootCityDrawers.outcome = { wrong: wrong, text: [content.pick(wrong ? voice?.refused : voice?.approved, new Date().getTime())].concat(said).filter(line => line.length > 0).join("\n") };
            if (!wrong)
                rootCityDrawers.happened();
        }
    }

    // At a drawer, or where one was.
    function begin(drawer) {
        forceActiveFocus();
        if (drawer) {
            path = [drawer];
            depth = 1;
        }
        outcome = null;
        desk.openDrawers();
    }

    function choose(level, index) {
        const folders = columns[level].folders;
        const kept = columns.slice(0, level).map(column => column.folders[column.index].key);

        forceActiveFocus();
        outcome = null;
        depth = level;
        path = kept.concat(folders[Math.max(0, Math.min(folders.length - 1, index))].key);
    }

    function step(by) {
        if (depth < columns.length)
            choose(depth, columns[depth].index + by);
    }

    function enter(decided) {
        if (onButton) {
            if (decided)
                act();
        } else if (depth < columns.length - 1 || file !== null && file.action !== null) {
            // What one stands on stays chosen when the list is read again.
            path = columns.map(column => column.folders[column.index].key);
            depth++;
        }
    }

    function act() {
        if (desk.busy || !file || !file.action)
            return;
        const found = grammar.find(desk.commands, file.action.words.map(word => ({ text: word, quoted: true })));

        outcome = null;
        if (found)
            desk.run(grammar.argv(found.command, found.rest, desk.voice?.signature ?? ""), "drawers");
        else
            outcome = { wrong: true, text: desk.error || "wildpaper does not know this command: " + file.action.words[0] + "." };
    }
}
