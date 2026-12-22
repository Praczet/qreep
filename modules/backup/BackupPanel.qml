import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../components" as Components

// The backup page, in the QuestLog journal's family: three numbers, four weeks as a
// wave, a ring for each target, the rules, and how to get files back.
// Esc closes, R refreshes, M mounts the latest backup (or unmounts it), O opens it.
PanelWindow {
    id: rootBackupPanel

    required property QtObject controller
    required property QtObject theme
    required property var targetScreen

    readonly property QtObject bt: theme.modules.backup
    readonly property var facts: controller.facts
    readonly property string verdict: wording.verdict(facts, bt.staleAfter)
    readonly property int backedUpDays: facts ? facts.history.filter(day => day.result === "done").length : 0
    property real presence: 0
    property string copied: ""

    screen: targetScreen
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.namespace: "qreep-backup"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: controller.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: controller.open ? null : passThrough

    // While it leaves, clicks and the keyboard go to whatever is underneath.
    Region {
        id: passThrough
    }

    // The first frame is empty on purpose, or there is nothing to fade from.
    Component.onCompleted: Qt.callLater(() => presence = controller.open ? 1 : 0)

    // Linear on purpose: the entrance shapes each piece with its own curve.
    Behavior on presence {
        NumberAnimation {
            duration: rootBackupPanel.controller.open ? rootBackupPanel.bt.enterDuration : rootBackupPanel.bt.exitDuration
        }
    }

    // Slots, earliest first: three numbers, the weeks, two targets, restore, rules, footer.
    readonly property Components.QreepEntrance entrance: Components.QreepEntrance {
        presence: rootBackupPanel.presence
        leaving: !rootBackupPanel.controller.open
        slots: 9
    }

    Connections {
        target: rootBackupPanel.controller

        function onOpenChanged() {
            rootBackupPanel.presence = rootBackupPanel.controller.open ? 1 : 0;
        }
    }

    BackupText {
        id: wording
    }

    Timer {
        id: copiedTimer

        interval: rootBackupPanel.bt.copiedDuration
        onTriggered: rootBackupPanel.copied = ""
    }

    Shortcut {
        sequence: "Escape"
        onActivated: rootBackupPanel.controller.hide()
    }

    Shortcut {
        sequence: "Left"
        onActivated: rootBackupPanel.step(-1)
    }

    Shortcut {
        sequence: "Right"
        onActivated: rootBackupPanel.step(1)
    }

    Shortcut {
        sequence: "R"
        onActivated: rootBackupPanel.controller.refresh()
    }

    Shortcut {
        sequence: "M"
        onActivated: rootBackupPanel.controller.toggleMount()
    }

    Shortcut {
        sequence: "O"
        enabled: rootBackupPanel.controller.mounted
        onActivated: rootBackupPanel.controller.openMount()
    }

    // --- backdrop: the wallpaper, blurred, under a scrim ------------------------------
    FileView {
        id: wallpaperFile

        path: rootBackupPanel.theme.modules.wallpaper.currentWallpaperFile
        blockLoading: true
        printErrors: false
    }

    Image {
        id: wallpaper

        anchors.fill: parent
        source: wallpaperFile.text().trim().length > 0 ? "file://" + wallpaperFile.text().trim() : ""
        cache: false
        sourceSize.width: 480
        fillMode: Image.PreserveAspectCrop
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: wallpaper
        opacity: rootBackupPanel.entrance.backdrop()
        blurEnabled: true
        blur: 1
        blurMax: 48
        autoPaddingEnabled: false
    }

    Rectangle {
        anchors.fill: parent
        color: rootBackupPanel.bt.scrimColor
        opacity: rootBackupPanel.entrance.backdrop()
    }

    MouseArea {
        anchors.fill: parent
        onClicked: rootBackupPanel.controller.hide()
    }

    // --- the page ---------------------------------------------------------------------
    Column {
        id: page

        anchors.centerIn: parent
        spacing: 44
        // Smaller screens get the same page, smaller.
        scale: Math.min(1, (rootBackupPanel.width - rootBackupPanel.bt.pageMargin * 2) / implicitWidth, (rootBackupPanel.height - rootBackupPanel.bt.pageMargin * 2) / implicitHeight)

        // Three numbers.
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 110

            Repeater {
                model: rootBackupPanel.numbers()

                Column {
                    required property var modelData
                    required property int index

                    opacity: rootBackupPanel.entrance.shown(index)
                    transform: Translate {
                        y: -rootBackupPanel.entrance.rise(index) / 2
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: rootBackupPanel.entrance.count(parent.modelData.value, parent.index)
                        color: parent.modelData.tone
                        font.pixelSize: rootBackupPanel.bt.numberPixelSize
                        font.weight: Font.Light
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: parent.modelData.label
                        color: rootBackupPanel.bt.dimColor
                        font.pixelSize: rootBackupPanel.bt.captionPixelSize
                    }
                }
            }
        }

        // Four weeks, and the two targets.
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: rootBackupPanel.bt.gap

            Rectangle {
                width: rootBackupPanel.bt.wideCard
                height: rootBackupPanel.bt.topRowHeight
                opacity: rootBackupPanel.entrance.shown(3)
                scale: rootBackupPanel.entrance.scale(3)
                transform: Translate {
                    y: rootBackupPanel.entrance.rise(3)
                }
                radius: rootBackupPanel.bt.radius
                color: rootBackupPanel.bt.wideCardColor
                border.width: 1
                border.color: Qt.alpha(rootBackupPanel.verdictColor(), 0.5)

                MouseArea {
                    anchors.fill: parent
                }

                Text {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.margins: rootBackupPanel.bt.padding
                    text: "LAST FOUR WEEKS"
                    color: rootBackupPanel.bt.dimColor
                    font.pixelSize: rootBackupPanel.bt.headingPixelSize
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.5
                }

                // The legend, with dots coloured by the same functions as the beads, so it
                // follows the theme instead of naming colours that change with the wallpaper.
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: rootBackupPanel.bt.padding
                    spacing: 22

                    Repeater {
                        model: [
                            { label: "Home NAS", day: { result: "done", profile: "home" } },
                            { label: "Atlas share", day: { result: "done", profile: "work" } },
                            { label: "skipped", day: { result: "skipped" } },
                            { label: "failed", day: { result: "failed" } }
                        ]

                        Row {
                            required property var modelData

                            spacing: 7

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 10
                                height: 10
                                radius: 5
                                color: parent.modelData.day.result === "skipped" ? "transparent" : rootBackupPanel.bt.dayColor(parent.modelData.day)
                                border.width: parent.modelData.day.result === "skipped" ? 2 : 0
                                border.color: rootBackupPanel.bt.dayColor(parent.modelData.day)
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: parent.modelData.label
                                color: rootBackupPanel.bt.dimColor
                                font.pixelSize: rootBackupPanel.bt.smallPixelSize
                            }
                        }
                    }
                }

                Text {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: rootBackupPanel.bt.padding
                    text: rootBackupPanel.controller.loading ? "reading…" : rootBackupPanel.verdict
                    color: rootBackupPanel.verdictColor()
                    font.pixelSize: rootBackupPanel.bt.headingPixelSize
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.5
                    font.capitalization: Font.AllUppercase
                }

                BackupWave {
                    id: wave

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: -24
                    anchors.leftMargin: rootBackupPanel.bt.padding / 2
                    anchors.rightMargin: rootBackupPanel.bt.padding / 2
                    bt: rootBackupPanel.bt
                    days: rootBackupPanel.facts ? rootBackupPanel.facts.history : []
                    reveal: rootBackupPanel.entrance.reveal(3)
                }

                Column {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: rootBackupPanel.bt.padding
                    spacing: 6

                    Item {
                        width: parent.width
                        height: Math.max(dayLine.implicitHeight, arrows.height)

                        Text {
                            id: dayLine

                            anchors.left: parent.left
                            anchors.right: arrows.left
                            anchors.rightMargin: 16
                            anchors.verticalCenter: parent.verticalCenter
                            text: rootBackupPanel.shownDay() ? rootBackupPanel.dayText(rootBackupPanel.shownDay()) : rootBackupPanel.heroDetail()
                            textFormat: Text.PlainText
                            color: rootBackupPanel.bt.textColor
                            font.pixelSize: rootBackupPanel.bt.bodyPixelSize
                            elide: Text.ElideRight
                        }

                        // ‹ › walk the days, the same as the arrow keys.
                        Row {
                            id: arrows

                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 6

                            Repeater {
                                model: [{ glyph: "‹", step: -1 }, { glyph: "›", step: 1 }]

                                Rectangle {
                                    required property var modelData

                                    width: 30
                                    height: 26
                                    radius: 13
                                    color: arrowMouse.containsMouse ? rootBackupPanel.bt.commandColor : "transparent"
                                    border.width: 1
                                    border.color: rootBackupPanel.bt.borderColor

                                    Text {
                                        anchors.centerIn: parent
                                        anchors.verticalCenterOffset: -2
                                        text: parent.modelData.glyph
                                        color: arrowMouse.containsMouse ? rootBackupPanel.bt.accentColor : rootBackupPanel.bt.dimColor
                                        font.pixelSize: 20
                                    }

                                    MouseArea {
                                        id: arrowMouse

                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: rootBackupPanel.step(parent.modelData.step)
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        width: parent.width
                        text: rootBackupPanel.warningText()
                        textFormat: Text.PlainText
                        color: rootBackupPanel.bt.warningColor
                        font.pixelSize: rootBackupPanel.bt.smallPixelSize
                        elide: Text.ElideRight
                    }
                }
            }

            Repeater {
                model: rootBackupPanel.facts ? rootBackupPanel.facts.profiles : []

                Rectangle {
                    id: target

                    required property var modelData
                    required property int index

                    // The target's own colour, the same as its beads on the wave.
                    readonly property color tone: modelData.id === "home" ? rootBackupPanel.bt.homeColor : rootBackupPanel.bt.workColor

                    width: rootBackupPanel.bt.narrowCard
                    height: rootBackupPanel.bt.topRowHeight
                    opacity: rootBackupPanel.entrance.shown(4 + index)
                    scale: rootBackupPanel.entrance.scale(4 + index)
                    transform: Translate {
                        y: rootBackupPanel.entrance.rise(4 + target.index)
                    }
                    radius: rootBackupPanel.bt.radius
                    color: rootBackupPanel.bt.cardColor
                    border.width: 1
                    border.color: modelData.active ? Qt.alpha(tone, 0.5) : rootBackupPanel.bt.borderColor

                    MouseArea {
                        anchors.fill: parent
                    }

                    Column {
                        anchors.centerIn: parent
                        width: parent.width - rootBackupPanel.bt.padding
                        spacing: 22

                        Item {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: rootBackupPanel.bt.ringSize
                            height: width

                            Shape {
                                anchors.fill: parent
                                preferredRendererType: Shape.CurveRenderer

                                ShapePath {
                                    strokeColor: target.modelData.reachable ? target.tone : rootBackupPanel.bt.trackColor
                                    strokeWidth: target.modelData.active ? 10 : 6
                                    fillColor: "transparent"

                                    PathAngleArc {
                                        centerX: rootBackupPanel.bt.ringSize / 2
                                        centerY: rootBackupPanel.bt.ringSize / 2
                                        radiusX: rootBackupPanel.bt.ringSize / 2 - 8
                                        radiusY: radiusX
                                        sweepAngle: 360
                                    }
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: target.modelData.active ? "used now" : target.modelData.reachable ? "in reach" : "away"
                                color: target.modelData.reachable ? rootBackupPanel.bt.textColor : rootBackupPanel.bt.dimColor
                                font.pixelSize: rootBackupPanel.bt.namePixelSize
                                font.weight: Font.Light
                            }
                        }

                        Column {
                            width: parent.width
                            spacing: 6

                            Text {
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                text: target.modelData.name
                                color: rootBackupPanel.bt.textColor
                                font.pixelSize: rootBackupPanel.bt.namePixelSize
                                font.weight: Font.DemiBold
                            }

                            Text {
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                text: target.modelData.where
                                textFormat: Text.PlainText
                                elide: Text.ElideMiddle
                                color: rootBackupPanel.bt.dimColor
                                font.pixelSize: rootBackupPanel.bt.smallPixelSize
                            }

                            Text {
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                text: target.modelData.last ? "last backup " + wording.age(target.modelData.last, rootBackupPanel.facts.now) : target.modelData.reachable ? "no backup on record" : target.modelData.how
                                color: target.modelData.last ? target.tone : rootBackupPanel.bt.dimColor
                                font.pixelSize: rootBackupPanel.bt.smallPixelSize
                            }
                        }
                    }
                }
            }
        }

        // How to get things back, and the rules.
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: rootBackupPanel.bt.gap

            Rectangle {
                width: rootBackupPanel.bt.wideCard
                height: rootBackupPanel.bt.bottomRowHeight
                opacity: rootBackupPanel.entrance.shown(6)
                scale: rootBackupPanel.entrance.scale(6)
                transform: Translate {
                    y: rootBackupPanel.entrance.rise(6)
                }
                radius: rootBackupPanel.bt.radius
                color: rootBackupPanel.bt.cardColor
                border.width: 1
                border.color: rootBackupPanel.controller.mounted ? Qt.alpha(rootBackupPanel.bt.warningColor, 0.5) : rootBackupPanel.bt.borderColor

                MouseArea {
                    anchors.fill: parent
                }

                Column {
                    anchors.fill: parent
                    anchors.margins: rootBackupPanel.bt.padding
                    spacing: 18

                    Item {
                        width: parent.width
                        height: mountButton.height

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "GETTING THINGS BACK"
                            color: rootBackupPanel.bt.dimColor
                            font.pixelSize: rootBackupPanel.bt.headingPixelSize
                            font.weight: Font.DemiBold
                            font.letterSpacing: 1.5
                        }

                        Row {
                            anchors.right: parent.right
                            spacing: 10

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.min(implicitWidth, 640)
                                text: rootBackupPanel.mountText()
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: rootBackupPanel.controller.mountFailure.length > 0 ? rootBackupPanel.bt.badColor : rootBackupPanel.bt.warningColor
                                font.pixelSize: rootBackupPanel.bt.smallPixelSize
                            }

                            Components.QyButton {
                                visible: rootBackupPanel.controller.mounted
                                tokens: rootBackupPanel.theme.modules.qyui
                                text: "Open folder"
                                onClicked: rootBackupPanel.controller.openMount()
                            }

                            Components.QyButton {
                                id: mountButton

                                tokens: rootBackupPanel.theme.modules.qyui
                                text: rootBackupPanel.controller.mounting ? "Working…" : rootBackupPanel.controller.mounted ? "Unmount" : "Mount the latest"
                                checked: rootBackupPanel.controller.mounted
                                enabled: !rootBackupPanel.controller.mounting
                                onClicked: rootBackupPanel.controller.toggleMount()
                            }
                        }
                    }

                    Grid {
                        id: recipes

                        width: parent.width
                        columns: 2
                        columnSpacing: 32
                        rowSpacing: 20

                        Repeater {
                            model: rootBackupPanel.facts ? rootBackupPanel.recipes() : []

                            Column {
                                id: recipe

                                required property var modelData

                                width: (recipes.width - recipes.columnSpacing) / 2
                                spacing: 6

                                Text {
                                    width: parent.width
                                    text: recipe.modelData.title
                                    color: rootBackupPanel.bt.textColor
                                    font.pixelSize: rootBackupPanel.bt.bodyPixelSize
                                    font.weight: Font.DemiBold
                                }

                                Rectangle {
                                    width: parent.width
                                    height: command.implicitHeight + 14
                                    radius: 10
                                    color: commandMouse.containsMouse ? Qt.alpha(rootBackupPanel.bt.accentColor, 0.12) : rootBackupPanel.bt.commandColor

                                    Text {
                                        id: command

                                        anchors {
                                            left: parent.left
                                            right: copyLabel.left
                                            verticalCenter: parent.verticalCenter
                                            leftMargin: 12
                                            rightMargin: 8
                                        }
                                        text: recipe.modelData.command
                                        textFormat: Text.PlainText
                                        elide: Text.ElideRight
                                        color: rootBackupPanel.bt.textColor
                                        font.family: "monospace"
                                        font.pixelSize: rootBackupPanel.bt.smallPixelSize
                                    }

                                    Text {
                                        id: copyLabel

                                        anchors.right: parent.right
                                        anchors.rightMargin: 12
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: rootBackupPanel.copied === recipe.modelData.command ? "copied" : "copy"
                                        color: commandMouse.containsMouse || rootBackupPanel.copied === recipe.modelData.command ? rootBackupPanel.bt.accentColor : rootBackupPanel.bt.dimColor
                                        font.pixelSize: rootBackupPanel.bt.smallPixelSize
                                    }

                                    // The whole line copies: the command is usually too long to aim at.
                                    MouseArea {
                                        id: commandMouse

                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: rootBackupPanel.copy(recipe.modelData.command)
                                    }
                                }

                                Text {
                                    width: parent.width
                                    text: recipe.modelData.note
                                    textFormat: Text.PlainText
                                    color: rootBackupPanel.bt.dimColor
                                    font.pixelSize: rootBackupPanel.bt.smallPixelSize
                                    wrapMode: Text.Wrap
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                width: rootBackupPanel.bt.narrowCard * 2 + rootBackupPanel.bt.gap
                height: rootBackupPanel.bt.bottomRowHeight
                opacity: rootBackupPanel.entrance.shown(7)
                scale: rootBackupPanel.entrance.scale(7)
                transform: Translate {
                    y: rootBackupPanel.entrance.rise(7)
                }
                radius: rootBackupPanel.bt.radius
                color: rootBackupPanel.bt.cardColor
                border.width: 1
                border.color: rootBackupPanel.bt.borderColor

                MouseArea {
                    anchors.fill: parent
                }

                Column {
                    anchors.fill: parent
                    anchors.margins: rootBackupPanel.bt.padding
                    spacing: 18

                    Text {
                        text: "THE RULES"
                        color: rootBackupPanel.bt.dimColor
                        font.pixelSize: rootBackupPanel.bt.headingPixelSize
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.5
                    }

                    Grid {
                        id: rules

                        width: parent.width
                        columns: 2
                        columnSpacing: 18
                        rowSpacing: 9

                        Repeater {
                            model: rootBackupPanel.ruleRows()

                            Text {
                                required property var modelData
                                required property int index

                                width: index % 2 === 0 ? 62 : rules.width - 62 - rules.columnSpacing
                                text: String(modelData.text)
                                textFormat: Text.PlainText
                                wrapMode: Text.Wrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                                color: index % 2 === 0 ? rootBackupPanel.bt.dimColor : modelData.warn ? rootBackupPanel.bt.warningColor : rootBackupPanel.bt.textColor
                                font.pixelSize: rootBackupPanel.bt.smallPixelSize
                            }
                        }
                    }
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            opacity: rootBackupPanel.entrance.shown(8)
            text: rootBackupPanel.footer()
            textFormat: Text.PlainText
            horizontalAlignment: Text.AlignHCenter
            color: rootBackupPanel.controller.failure.length > 0 ? rootBackupPanel.bt.badColor : rootBackupPanel.bt.dimColor
            font.pixelSize: rootBackupPanel.bt.captionPixelSize
        }
    }

    function verdictColor() {
        switch (verdict) {
        case "safe":
            return bt.goodColor;
        case "running":
            return bt.accentColor;
        case "failed":
            return bt.badColor;
        case "stale":
            return bt.warningColor;
        default:
            return bt.dimColor;
        }
    }

    function numbers() {
        if (!facts)
            return [{ value: "…", label: "reading", tone: bt.dimColor }];

        const first = verdict === "running" ? { value: "now", label: "backing up", tone: bt.accentColor } : verdict === "failed" ? { value: "failed", label: "the last run", tone: bt.badColor } : { value: facts.last ? wording.age(facts.last.end, facts.now) : "never", label: "last backup", tone: verdictColor() };
        const stored = facts.last ? wording.bytes(facts.last.stored) : "";

        return [
            first,
            { value: backedUpDays, label: "of " + facts.history.length + " days backed up", tone: backedUpDays >= facts.history.length - 3 ? bt.goodColor : bt.warningColor },
            { value: stored.length > 0 ? stored : "?", label: "kept on the " + profileName(facts.last ? facts.last.profile : ""), tone: bt.accentColor }
        ];
    }

    function profileName(id) {
        const found = facts ? facts.profiles.find(profile => profile.id === id) : null;

        return found ? found.name : id && id !== "unknown" ? id : "target";
    }

    function heroDetail() {
        if (!facts)
            return "";
        if (verdict === "running")
            return "Backing up to the " + profileName(facts.running.profile) + ". The bar's Borg pill shows the progress.";
        if (verdict === "failed")
            return (facts.running.message || "Borg gave no reason.") + " The log: journalctl --user -u borg-backup -n 50";

        const last = facts.last;
        if (!last)
            return "No finished backup on record in ~/.cache/qreep/borg/final.json.";

        const parts = [Qt.formatDateTime(new Date(last.end * 1000), "dddd HH:mm") + " to the " + profileName(last.profile)];
        const added = wording.bytes(last.added);
        const took = wording.duration(last.duration);

        if (added.length > 0)
            parts.push(added + " new of " + wording.bytes(last.size));
        if (last.files)
            parts.push(Number(last.files).toLocaleString(Qt.locale(), "f", 0) + " files");
        if (took.length > 0)
            parts.push("took " + took);
        return parts.join("  ·  ");
    }

    function warningText() {
        const warnings = facts && facts.last ? facts.last.warnings : 0;

        if (warnings > 0)
            return warnings + (warnings === 1 ? " file was" : " files were") + " skipped. The doctor names them; the list is in ~/.cache/qreep/borg/warnings.json.";
        return "";
    }

    function dayText(day) {
        const names = {
            done: "backed up",
            skipped: "skipped, no target in reach",
            failed: "failed",
            running: "started, never finished",
            none: "the timer did not run (machine off?)"
        };

        const where = day.result === "done" && (day.profile === "home" || day.profile === "work") ? " to the " + profileName(day.profile) : "";
        const added = day.added ? ", " + wording.bytes(day.added) + " new" : "";

        return Qt.formatDate(new Date(day.day + "T12:00:00"), "dddd d MMMM") + "  ·  " + names[day.result] + where + added;
    }

    function ruleRows() {
        if (!facts)
            return [];

        const schedule = facts.schedule;
        const create = facts.rules.create;
        const rows = [];
        const add = (label, text, warn) => rows.push({ text: label }, { text: text, warn: Boolean(warn) });

        add("Runs", schedule.backup ? "Daily; a missed run catches up after boot. Next " + wording.when(schedule.backup.next, facts.now) + "." : "Timer state unknown.");

        let check = "";
        let checkWarn = false;

        if (schedule.checkRunning)
            check = "Running now. ";
        else if (!schedule.lastCheck)
            check = "No finished check in 60 days. ";
        else if (schedule.lastCheckStarted && schedule.lastCheckStarted > schedule.lastCheck + 60) {
            check = "The one from " + Qt.formatDate(new Date(schedule.lastCheckStarted * 1000), "d MMM") + " never finished; last good " + Qt.formatDate(new Date(schedule.lastCheck * 1000), "d MMM") + ". ";
            checkWarn = true;
        } else
            check = "Weekly, last finished " + Qt.formatDate(new Date(schedule.lastCheck * 1000), "d MMM") + ". ";
        if (schedule.check)
            check += "Next " + wording.when(schedule.check.next, facts.now) + ".";
        add("Checks", check, checkWarn || !schedule.lastCheck);

        if (facts.rules.keep.length > 0)
            add("Keeps", wording.keep(facts.rules.keep) + ". Pruned after each backup.");
        if (create)
            add("Takes", create.sources.join(", ") + (create.oneFileSystem ? ", one file system" : ""));
        if (facts.rules.excludes.count !== null)
            add("Skips", facts.rules.excludes.count + " patterns in " + facts.rules.excludes.path);
        if (create)
            add("Packs", create.compression);
        return rows;
    }

    function mountText() {
        if (controller.mountFailure.length > 0)
            return controller.mountFailure;
        if (controller.mounted)
            return "Mounted at " + facts.mount.path + ". Unmount when done: the next backup waits for it.";
        return "";
    }

    function recipes() {
        const path = facts.mount.path;

        return [
            {
                title: "Look around in the latest backup",
                command: "borg-mount-last",
                note: "Read-only at " + path + ", same as the button. Copy out what you need, then borg-umount-last."
            },
            {
                title: "Pick an older one",
                command: "borg-list && borg-mount ARCHIVE /tmp/borg-old",
                note: "borg-list prints the archives, oldest first. Unmount with fusermount -u /tmp/borg-old."
            },
            {
                title: "One file, without mounting",
                command: "cd /tmp && bash -c 'source ~/.local/bin/borg-env && borg_run extract \"$BORG_REPO::ARCHIVE\" home/adam/path/to/file'",
                note: "Writes into the folder you are in, with the full path. Run it from /tmp, never from /, or it overwrites the live file."
            },
            {
                title: "Prove it works",
                command: "systemctl --user start borg-check.service",
                note: "Reads the whole repository, about 25 minutes. The real test is a restore: mount the latest, open a file you know."
            }
        ];
    }

    function footer() {
        if (controller.failure.length > 0)
            return "Could not read the backup state: " + controller.failure + ". Run python3 tools/backup/backup.py overview in the Qreep folder to see the whole error.";

        const skipped = facts ? facts.skipped.map(skip => "Could not read " + skip.part + ": " + skip.reason) : [];

        return skipped.concat(["←→ walk the days   R refresh   M mount   click a command to copy   Esc"]).join("\n");
    }

    // The day the line under the wave talks about: the hovered one, else the chosen one.
    function shownDay() {
        if (wave.hovered)
            return wave.hovered;
        return facts && wave.selected >= 0 ? facts.history[wave.selected] || null : null;
    }

    // From nothing chosen, the first step lands on today; the ends stop, they do not wrap.
    function step(direction) {
        const count = facts ? facts.history.length : 0;

        if (count === 0)
            return;
        wave.selected = wave.selected < 0 ? count - 1 : Math.max(0, Math.min(count - 1, wave.selected + direction));
    }

    function copy(text) {
        Quickshell.clipboardText = text;
        copied = text;
        copiedTimer.restart();
    }
}
