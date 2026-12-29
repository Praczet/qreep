import QtQuick
import "../../components" as Components

// Everything the city page shows, without a frame: the reason the city looks as it does,
// the air, today, the sky there, and the city's screens. A part the scene does not have is left out.
// No Quickshell imports, so it can be drawn offscreen.
Item {
    id: rootCityBody

    required property QtObject ct
    required property QtObject service
    // A normal window: the cards fill it, instead of the page keeping its drawn size.
    property bool windowed: false
    // The page drives this; the window leaves it at rest (Hyprland animates windows).
    property Components.QreepEntrance entrance: Components.QreepEntrance {
        presence: 1
        slots: 6
    }
    property date now: new Date()

    readonly property var report: service.report
    // For what a Loader makes: in there, `words: words` would mean itself.
    readonly property CityText wording: words
    readonly property var reason: report ? words.headline(report, now, !ruled) : null
    readonly property bool hasAir: report === null || Array.isArray(report.air)
    readonly property bool hasToday: report === null || Boolean(report.police || report.alert || report.events && report.events.length > 0)

    readonly property var broadcast: report ? words.broadcast(report, now) : null
    // Sector 84 has the screens, also while they are dark. Before the answer, every card is there and boots.
    readonly property bool hasScreens: broadcast !== null || report === null || Boolean(report.scene) && String(report.scene.id).startsWith("sector-84")

    // Until its all clear, the AI has this page too.
    readonly property var mayor: report ? words.mayor(report, now) : null

    // Ctrl+T pulls its plug: the truth, for so many seconds more.
    property int plugOut: 0
    readonly property bool claimed: mayor !== null && plugOut === 0
    // It follows `claimed` behind the static, so that nobody sees the change.
    property bool ruled: false
    property bool lookAsked: false
    // "" is the page, "console" the terminal (Ctrl+K), "drawers" the drawers (Ctrl+D),
    // "numbers" the refinement (Ctrl+N).
    // `view` follows what was asked for behind the static.
    property string viewAsked: ""
    property string view: ""
    // The drawer to open, "" for the one that was.
    property string drawer: ""
    readonly property var lies: ruled ? service.lies : null
    // Which lie each card tells; the numbers only grow. One card changes at a time.
    property int turn: 0
    property var told: [0, 0, 0, 0]
    property date liedAt: new Date()
    property int steps: 0
    // What it says when the plug is in again, for a few seconds.
    property string greeting

    signal closeRequested
    signal modeToggleRequested
    signal lookToggleRequested

    CityText {
        id: words
    }

    Binding {
        target: rootCityBody.ct
        property: "ai"
        value: rootCityBody.ruled
    }

    Binding {
        target: rootCityBody.ct
        property: "gaze"
        value: mouse.point.scenePosition
    }

    Binding {
        target: rootCityBody.ct
        property: "stage"
        value: rootCityBody.ruled && staring.running && rootCityBody.view === "" ? cards : null
    }

    readonly property int screenCount: 7
    readonly property bool started: ct.powered > 0

    // Longer when it has never asked: then there is nothing else to look at.
    Component.onCompleted: {
        ruled = claimed;
        ct.bootStep = report ? 55 : 110;
        ct.powered = 0;
        booting.start();
    }

    Timer {
        id: booting

        interval: rootCityBody.ct.bootStep * 20
    }

    // The city has answered: one screen after another.
    Timer {
        interval: 140
        repeat: true
        running: !booting.running && rootCityBody.report !== null && rootCityBody.ct.powered < rootCityBody.screenCount
        onTriggered: rootCityBody.ct.powered++
    }

    Binding {
        target: rootCityBody.ct
        property: "bootState"
        value: rootCityBody.report ? "answered" : rootCityBody.service.error.length > 0 ? "failed" : "asking"
    }

    Binding {
        target: rootCityBody.ct
        property: "bootWords"
        value: rootCityBody.service.desk.voice?.boot ?? null
    }

    onClaimedChanged: change.play()

    // The look can also change from outside (IPC, KIP): then the static comes late.
    Connections {
        target: rootCityBody.ct

        function onCrtChanged() {
            change.late();
        }
    }

    onRuledChanged: {
        if (!ruled)
            return;
        told = told.map(() => Math.floor(Math.random() * 60));
        liedAt = new Date();
        steps = 0;
    }

    Timer {
        interval: 1000
        repeat: true
        running: rootCityBody.plugOut > 0
        onTriggered: {
            rootCityBody.plugOut--;
            if (rootCityBody.plugOut === 0 && rootCityBody.service.lies) {
                rootCityBody.greeting = words.lie(rootCityBody.service.lies, "plugged", Math.floor(Math.random() * 60));
                greeted.restart();
            }
        }
    }

    Timer {
        id: greeted

        interval: 5000
        onTriggered: rootCityBody.greeting = ""
    }

    // The next card, the next lie.
    Timer {
        interval: 4500
        repeat: true
        running: rootCityBody.lies !== null && !staring.running
        onTriggered: rootCityBody.lieAgain()
    }

    Timer {
        interval: 2000
        repeat: true
        running: rootCityBody.lies !== null
        onTriggered: rootCityBody.steps++
    }

    // Now and then all screens are one eye.
    Timer {
        interval: 24000
        repeat: true
        running: rootCityBody.ruled
        onTriggered: staring.restart()
    }

    Timer {
        id: staring

        interval: 4200
    }

    Binding {
        target: rootCityBody.ct
        property: "aiColor"
        value: rootCityBody.mayor ? rootCityBody.mayor.color : "#3df2a0"
    }

    HoverHandler {
        id: mouse
    }

    Loader {
        anchors.fill: parent
        active: rootCityBody.ruled
        opacity: rootCityBody.entrance.backdrop()

        sourceComponent: CityWall {
            ct: rootCityBody.ct
            keepClear: Qt.rect((rootCityBody.width - page.width * page.scale) / 2, (rootCityBody.height - page.height * page.scale) / 2, page.width * page.scale, page.height * page.scale)
        }
    }

    Timer {
        interval: 15000
        running: true
        repeat: true
        onTriggered: rootCityBody.now = new Date()
    }

    Connections {
        target: rootCityBody.service

        function onReportChanged() {
            rootCityBody.now = new Date();
        }
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        onActivated: {
            if (rootCityBody.view === "")
                rootCityBody.closeRequested();
            else if (rootCityBody.view !== "console" || !terminal.item.back())
                rootCityBody.show("");
        }
    }

    Shortcut {
        sequence: "Ctrl+R"
        enabled: rootCityBody.view !== "console"
        context: Qt.WindowShortcut
        onActivated: {
            rootCityBody.service.refresh();
            if (rootCityBody.view === "drawers")
                rootCityBody.service.desk.openDrawers();
        }
    }

    Shortcut {
        sequences: ["Ctrl+Return", "Ctrl+Enter"]
        context: Qt.WindowShortcut
        onActivated: rootCityBody.modeToggleRequested()
    }

    Shortcut {
        sequence: "Ctrl+T"
        context: Qt.WindowShortcut
        onActivated: {
            if (change.running)
                return;
            if (rootCityBody.mayor) {
                rootCityBody.pullPlug();
            } else {
                rootCityBody.lookAsked = true;
                change.play();
            }
        }
    }

    Shortcut {
        sequence: "Ctrl+K"
        context: Qt.WindowShortcut
        onActivated: rootCityBody.toggle("console")
    }

    Shortcut {
        sequence: "Ctrl+D"
        context: Qt.WindowShortcut
        onActivated: rootCityBody.toggle("drawers")
    }

    Shortcut {
        sequence: "Ctrl+N"
        context: Qt.WindowShortcut
        onActivated: rootCityBody.toggle("numbers")
    }

    Loader {
        id: terminal

        // Kept once made, with what is on its paper.
        property bool wanted: false

        anchors.centerIn: parent
        width: Math.min(rootCityBody.ct.consoleWidth, parent.width - 2 * page.margin)
        height: Math.min(rootCityBody.ct.consoleHeight, parent.height - 2 * page.margin)
        active: wanted
        visible: rootCityBody.view === "console"
        opacity: rootCityBody.entrance.shown(1)
        transform: Translate {
            x: change.tear
        }

        sourceComponent: CityConsole {
            ct: rootCityBody.ct
            desk: rootCityBody.service.desk
            onHappened: rootCityBody.service.refresh()
            onDismissed: rootCityBody.show("")
            onNumbersAsked: house => {
                rootCityBody.drawer = house;
                rootCityBody.show("numbers");
            }
            onDrawersAsked: name => {
                rootCityBody.drawer = name;
                rootCityBody.show("drawers");
            }
        }
    }

    Loader {
        id: cabinet

        property bool wanted: false

        anchors.fill: terminal
        active: wanted
        visible: rootCityBody.view === "drawers"
        opacity: rootCityBody.entrance.shown(1)
        transform: Translate {
            x: change.tear
        }

        sourceComponent: CityDrawers {
            ct: rootCityBody.ct
            desk: rootCityBody.service.desk
            words: rootCityBody.wording
            report: rootCityBody.report
            now: rootCityBody.now
            onHappened: rootCityBody.service.refresh()
        }
    }

    Loader {
        id: refinement

        property bool wanted: false

        anchors.fill: terminal
        active: wanted
        visible: rootCityBody.view === "numbers"
        opacity: rootCityBody.entrance.shown(1)
        transform: Translate {
            x: change.tear
        }

        sourceComponent: CityRefinement {
            ct: rootCityBody.ct
            desk: rootCityBody.service.desk
            wanted: rootCityBody.report?.appnumber ?? ""
            onHappened: rootCityBody.service.refresh()
        }
    }

    Column {
        id: page

        readonly property int margin: rootCityBody.windowed ? rootCityBody.ct.windowMargin : rootCityBody.ct.pageMargin
        readonly property real roomWidth: rootCityBody.width - margin * 2
        readonly property real roomHeight: rootCityBody.height - margin * 2
        readonly property real cardsWidth: rootCityBody.ct.airWidth + rootCityBody.ct.todayWidth + rootCityBody.ct.skyWidth + (rootCityBody.hasScreens ? rootCityBody.ct.screensWidth : 0)
        readonly property real gaps: rootCityBody.ct.gap * (rootCityBody.hasScreens ? 3 : 2)
        readonly property real drawnWidth: rootCityBody.windowed ? Math.max(cardsWidth * rootCityBody.ct.windowMinShare + gaps, roomWidth) : cardsWidth + gaps
        // The cards share what the window has; the page has them as drawn.
        readonly property real share: (drawnWidth - gaps) / cardsWidth
        readonly property real cardHeight: rootCityBody.windowed ? Math.max(rootCityBody.ct.windowMinCardHeight, roomHeight - heading.height - footer.height - spacing * 2) : rootCityBody.ct.cardHeight

        visible: rootCityBody.view === ""
        anchors.centerIn: parent
        transform: Translate {
            x: change.tear
        }
        width: drawnWidth
        spacing: rootCityBody.windowed ? rootCityBody.ct.windowSpacing : rootCityBody.ct.pageSpacing
        scale: Math.min(1, roomWidth / drawnWidth, roomHeight / Math.max(1, implicitHeight))

        // The reason.
        Column {
            id: heading

            width: parent.width
            spacing: 6
            opacity: rootCityBody.entrance.shown(0)
            transform: Translate {
                y: -rootCityBody.entrance.rise(0) / 2
            }

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: rootCityBody.ruled && rootCityBody.greeting.length > 0 ? rootCityBody.greeting : rootCityBody.reason && rootCityBody.started ? rootCityBody.reason.title : rootCityBody.service.error.length > 0 ? "No word from the city" : "Asking the city…"
                textFormat: Text.PlainText
                color: rootCityBody.ct.textColor
                font.family: rootCityBody.ct.fontFamily
                font.pixelSize: rootCityBody.ct.headingPixelSize
                font.weight: Font.Light
                elide: Text.ElideRight
            }

            Text {
                visible: text.length > 0
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                // It keeps its line while the page starts.
                text: !rootCityBody.started ? " " : rootCityBody.reason ? rootCityBody.reason.note : ""
                textFormat: Text.PlainText
                color: rootCityBody.ct.accentColor
                font.family: rootCityBody.ct.fontFamily
                font.pixelSize: rootCityBody.ct.bodyPixelSize + 2
                elide: Text.ElideRight
            }
        }

        Row {
            id: cards

            anchors.horizontalCenter: parent.horizontalCenter
            spacing: rootCityBody.ct.gap

            CityAir {
                id: airCard

                bootOrder: 0
                visible: rootCityBody.hasAir
                ct: rootCityBody.ct
                words: words
                air: rootCityBody.lies ? words.liedAir(rootCityBody.lieOf("air", 0), rootCityBody.steps) : words.air(rootCityBody.report, rootCityBody.now)
                title: rootCityBody.lies ? rootCityBody.lieOf("air", 0).title : ""
                fill: rootCityBody.entrance.reveal(1)
                width: rootCityBody.ct.airWidth * page.share
                height: page.cardHeight
                opacity: rootCityBody.entrance.shown(1)
                scale: rootCityBody.entrance.scale(1)
                transform: Translate {
                    y: rootCityBody.entrance.rise(1)
                }
            }

            CityToday {
                id: todayCard

                bootOrder: 1
                visible: rootCityBody.hasToday
                ct: rootCityBody.ct
                words: words
                report: rootCityBody.report
                lie: rootCityBody.lieOf("today", 1)
                liedAt: rootCityBody.liedAt
                now: rootCityBody.now
                width: rootCityBody.ct.todayWidth * page.share
                height: page.cardHeight
                opacity: rootCityBody.entrance.shown(2)
                scale: rootCityBody.entrance.scale(2)
                transform: Translate {
                    y: rootCityBody.entrance.rise(2)
                }
            }

            CitySky {
                id: skyCard

                bootOrder: 2
                ct: rootCityBody.ct
                words: words
                report: rootCityBody.report || ({})
                lie: rootCityBody.lieOf("sky", 2)
                width: rootCityBody.ct.skyWidth * page.share
                height: page.cardHeight
                opacity: rootCityBody.entrance.shown(3)
                scale: rootCityBody.entrance.scale(3)
                transform: Translate {
                    y: rootCityBody.entrance.rise(3)
                }
            }

            CityScreens {
                visible: rootCityBody.hasScreens
                ct: rootCityBody.ct
                broadcast: rootCityBody.broadcast
                words: words
                stats: words.statistics(rootCityBody.report)
                wanted: words.wanted(rootCityBody.report)
                noone: words.noone(rootCityBody.report)
                eyes: [0, 1, 2].map(eye => words.lie(rootCityBody.service.lies, "eyes", rootCityBody.told[3] + eye) || "")
                width: rootCityBody.ct.screensWidth * page.share
                height: page.cardHeight
                opacity: rootCityBody.entrance.shown(4)
                scale: rootCityBody.entrance.scale(4)
                transform: Translate {
                    y: rootCityBody.entrance.rise(4)
                }
            }
        }

        Column {
            id: footer

            width: parent.width
            spacing: 12
            opacity: rootCityBody.entrance.shown(5)

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: words.footer(rootCityBody.service.answeredAt, rootCityBody.service.error, rootCityBody.now)
                textFormat: Text.PlainText
                color: rootCityBody.service.error.length > 0 ? rootCityBody.ct.warningColor : rootCityBody.ct.dimColor
                font.family: rootCityBody.ct.fontFamily
                font.pixelSize: rootCityBody.ct.bodyPixelSize
                wrapMode: Text.Wrap
            }

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: "Ctrl+R ask again   " + (rootCityBody.plugOut > 0 ? "The AI is back in " + rootCityBody.plugOut + " s" : rootCityBody.ct.ai ? "Ctrl+T pull the plug" : "Ctrl+T " + (rootCityBody.ct.crt ? "cards" : "old screens")) + "   Ctrl+K terminal   Ctrl+D drawers   Ctrl+N numbers   Ctrl+Enter " + (rootCityBody.windowed ? "full screen" : "window") + "   Esc"
                color: rootCityBody.ct.faintColor
                font.family: rootCityBody.ct.fontFamily
                font.pixelSize: rootCityBody.ct.bodyPixelSize - 1
            }
        }
    }

    CityStatic {
        id: change

        anchors.fill: parent
        ct: rootCityBody.ct
        channel: rootCityBody.view === "console" ? "CH 01" : rootCityBody.view === "drawers" ? "CH 02" : rootCityBody.view === "numbers" ? "CH 03" : rootCityBody.ct.ai ? "CH 00" : rootCityBody.ct.crt ? "CH 85" : "CH 84"

        onSwap: {
            rootCityBody.ruled = rootCityBody.claimed;
            // Not again when only the look changes.
            if (rootCityBody.view !== rootCityBody.viewAsked) {
                const shown = { "console": terminal, "drawers": cabinet, "numbers": refinement }[rootCityBody.viewAsked];

                rootCityBody.view = rootCityBody.viewAsked;
                if (shown) {
                    shown.wanted = true;
                    shown.item.begin(rootCityBody.drawer);
                    rootCityBody.drawer = "";
                }
            }
            if (rootCityBody.lookAsked)
                rootCityBody.lookToggleRequested();
            rootCityBody.lookAsked = false;
        }
        // The claim can change again while it plays.
        onRunningChanged: {
            if (!running && (rootCityBody.ruled !== rootCityBody.claimed || rootCityBody.view !== rootCityBody.viewAsked))
                Qt.callLater(play);
        }
    }

    function toggle(name) {
        show(view === name ? "" : name);
    }

    function show(name) {
        viewAsked = name;
        change.play();
    }

    function lieOf(part, card) {
        return words.lie(lies, part, told[card]);
    }

    function lieAgain() {
        const card = turn++ % 4;

        told = told.map((number, index) => index === card ? number + (index === 3 ? 3 : 1) : number);
        if (card === 0)
            steps = 0;
        if (card === 1)
            liedAt = new Date();
        [airCard, todayCard, skyCard][card]?.glitch();
    }

    function pullPlug() {
        plugOut = plugOut > 0 ? 0 : 10;
    }
}
