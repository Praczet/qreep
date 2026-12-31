import QtQuick
import "../../components" as Components

// The bar page: start mode and position, then one column per slot. Drag a card to move it, or use
// the keyboard: arrows select, Shift+arrows move, Space shows/hides, P pins. Every
// change goes through the bar's own services and lands on the bar immediately, so
// the bar itself is the preview.
Item {
    id: rootQyuiBarPage

    required property QtObject theme
    required property QtObject entrance
    property var bar: null
    readonly property QtObject t: theme.modules.qyuiLook
    readonly property var layoutService: bar ? bar.layoutService : null
    readonly property var pillState: bar ? bar.pillStateService : null
    readonly property var modeService: bar ? bar.modeService : null
    readonly property var vitals: bar ? bar.vitalsController : null
    readonly property var slotNames: ["left", "center", "right"]
    readonly property var slots: layoutService ? layoutService.slots : ({ left: [], center: [], right: [] })

    property string selectedId: "clock"
    readonly property int selectedSlot: slotNames.indexOf(slotOf(selectedId))
    readonly property real columnWidth: (width - t.columnSpacing * 2) / 3

    // Dragging: which card, where the pointer is (page coordinates), where it would land.
    property string dragId: ""
    property real dragX: 0
    property real dragY: 0
    property string dropSlot: ""
    property int dropIndex: 0

    // `waiting` says why an enabled pill may not be on the bar right now.
    readonly property var catalog: ({
            "launcher": { label: "Launcher", icon: "󰀻", about: "Opens KIP. Always on, so there is always a way in.", waiting: "not shown in collapsed mode" },
            "city": { label: "City", icon: "󰅆", about: "A skyline that opens the city page: why the wallpaper looks as it does." },
            "workspaces": { label: "Workspaces", icon: "󰕰", about: "Hyprland workspaces, with a client popup." },
            "potato-fast": { label: "Potato Fast", icon: "󰁪", about: "POTATO state from potato-fast. Stops polling while hidden." },
            "timer": { label: "Timer", icon: "󰔛", about: "The running timer.", waiting: "waiting for a timer" },
            "record": { label: "Recording", icon: "󰑋", about: "Elapsed time while wf-recorder runs. Click saves, right click discards.", waiting: "waiting for a recording" },
            "awake": { label: "Stay awake", icon: "󰅶", about: "Shows while idle is held off, by you or a recording. Click lets it sleep.", waiting: "nothing is holding the screen awake" },
            "dnd": { label: "Do not disturb", icon: "󰂛", about: "Shows while popups are quiet, with how many were held back. Click turns it off.", waiting: "do not disturb is off" },
            "doctor": { label: "Doctor", icon: "󰓙", about: "Shows only while something is wrong with the machine. Click says what, and what to do.", waiting: "nothing is wrong" },
            "resume": { label: "Where was I?", icon: "󰋚", about: "A thread with a badge: how many todos are for today or late. Click opens the page." },
            "questlog": { label: "Quests", icon: "󰓾", about: "The quest updated last as a wave, and how many wait. Opens up when a step is finished. Click opens the journal.", waiting: "no active quest" },
            "clock": { label: "Clock", icon: "󰥔", about: "Time, event dots, calendar popup." },
            "mpris": { label: "Media", icon: "󰎆", about: "Current playback, with a player popup." },
            "upchecker": { label: "Updates", icon: "󰏕", about: "Pending updates. Its panel stays on the right wherever this sits." },
            "monitorprofile": { label: "Monitor profile", icon: "󰍹", about: "The monitor layout Hyprland reports." },
            "nightlight": { label: "Night light", icon: "󰖔", about: "hyprsunset temperature. Click opens on/off and presets, scroll warms or cools.", waiting: "hyprsunset is not answering" },
            "thememode": { label: "Theme", icon: "󰽥", about: "Dark or light desktop (spore mode). Click switches, right click picks the light/dark pair. Each switch replants for about a minute." },
            "borg": { label: "Borg", icon: "󰀼", about: "Backup status. Keeps checking while hidden." },
            "vitals": { label: "Vitals", icon: "󰓅", about: "System gauges. Stops polling while hidden.", waiting: "no indicators on" },
            "battery": { label: "Battery", icon: "󰁹", about: "Battery state from UPower." },
            "network": { label: "Network", icon: "󰤨", about: "Wired, Wi-Fi and Bluetooth, with a panel." },
            "language": { label: "Language", icon: "󰗊", about: "Keyboard layout. Click cycles." },
            "wayvibes": { label: "Wayvibes", icon: "󰝚", about: "Key and click sounds through wayvibes-manager. Click turns them on or off. Stops polling while hidden." },
            "volume": { label: "Volume", icon: "󰕾", about: "Output volume. Scroll to change, click to mute, right click picks the device." },
            "tray": { label: "Tray", icon: "󰇘", about: "StatusNotifier items.", waiting: "no tray items" },
            "power": { label: "Power", icon: "󰐥", about: "Power menu. Always on, so there is always a way out. Its panel stays on the right.", waiting: "not shown in collapsed mode" }
        })

    // The right slot is the long one; the other two share theirs with the detail.
    function columnHeight(index) {
        return columnRow.height - (index < 2 ? t.detailHeight + t.columnSpacing : 0);
    }

    function canHide(id) {
        return pillState !== null && pillState.isKnownPill(id);
    }

    function statusOf(id) {
        if (!bar || !bar.pillItems[id])
            return "";

        if (canHide(id) && !pillState.isVisible(id))
            return "hidden";

        if (bar.pillItems[id].visible)
            return "";

        return catalog[id].waiting || "not showing";
    }

    function slotOf(id) {
        return slotNames.find(slot => slots[slot].indexOf(id) >= 0) || "";
    }

    // Arrow keys. dx crosses slots at the same row, dy walks the slot.
    function selectBy(dx, dy) {
        const slot = slotOf(selectedId);

        if (!slot)
            return;

        const index = slots[slot].indexOf(selectedId);
        const nextSlot = slotNames[slotNames.indexOf(slot) + dx];

        if (dx !== 0 && nextSlot && slots[nextSlot].length > 0)
            selectedId = slots[nextSlot][Math.min(index, slots[nextSlot].length - 1)];
        else if (dy !== 0 && slots[slot][index + dy])
            selectedId = slots[slot][index + dy];
    }

    function moveBy(dx, dy) {
        const slot = slotOf(selectedId);

        if (!slot || !layoutService)
            return;

        const index = slots[slot].indexOf(selectedId);
        const nextSlot = slotNames[slotNames.indexOf(slot) + dx];

        if (dx !== 0 && nextSlot)
            layoutService.move(selectedId, nextSlot, index);
        else if (dy !== 0 && index + dy >= 0)
            layoutService.move(selectedId, slot, index + dy);
    }

    function updateDrop() {
        for (let index = 0; index < columns.count; index++) {
            const column = columns.itemAt(index);
            const point = column.mapFromItem(rootQyuiBarPage, dragX, dragY);

            if (point.x < 0 || point.x > column.width)
                continue;

            const list = slots[column.slot];
            const rows = list.filter(id => id !== dragId).length;
            const pitch = t.cardHeight + t.cardSpacing;
            const y = column.mapToContent(point.y);

            dropSlot = column.slot;
            // Rows above the dragged card count it, so the marker sits where the eye expects.
            dropIndex = Math.max(0, Math.min(Math.round(y / pitch), list.length));
            return;
        }

        dropSlot = "";
    }

    function finishDrag() {
        if (dragId.length > 0 && dropSlot.length > 0 && layoutService) {
            const list = slots[dropSlot];
            const from = list.indexOf(dragId);

            // move() takes the position with the card already out of the list.
            layoutService.move(dragId, dropSlot, from >= 0 && from < dropIndex ? dropIndex - 1 : dropIndex);
        }

        dragId = "";
        dropSlot = "";
    }

    Shortcut { sequence: "Left"; context: Qt.WindowShortcut; onActivated: rootQyuiBarPage.selectBy(-1, 0) }
    Shortcut { sequence: "Right"; context: Qt.WindowShortcut; onActivated: rootQyuiBarPage.selectBy(1, 0) }
    Shortcut { sequence: "Up"; context: Qt.WindowShortcut; onActivated: rootQyuiBarPage.selectBy(0, -1) }
    Shortcut { sequence: "Down"; context: Qt.WindowShortcut; onActivated: rootQyuiBarPage.selectBy(0, 1) }
    Shortcut { sequence: "Shift+Left"; context: Qt.WindowShortcut; onActivated: rootQyuiBarPage.moveBy(-1, 0) }
    Shortcut { sequence: "Shift+Right"; context: Qt.WindowShortcut; onActivated: rootQyuiBarPage.moveBy(1, 0) }
    Shortcut { sequence: "Shift+Up"; context: Qt.WindowShortcut; onActivated: rootQyuiBarPage.moveBy(0, -1) }
    Shortcut { sequence: "Shift+Down"; context: Qt.WindowShortcut; onActivated: rootQyuiBarPage.moveBy(0, 1) }
    Shortcut {
        sequence: "Space"
        context: Qt.WindowShortcut
        onActivated: {
            if (rootQyuiBarPage.canHide(rootQyuiBarPage.selectedId))
                rootQyuiBarPage.pillState.toggle(rootQyuiBarPage.selectedId);
        }
    }
    Shortcut {
        sequence: "P"
        context: Qt.WindowShortcut
        onActivated: {
            if (rootQyuiBarPage.canHide(rootQyuiBarPage.selectedId))
                rootQyuiBarPage.pillState.togglePinned(rootQyuiBarPage.selectedId);
        }
    }

    Item {
        id: modeRow

        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
        }
        height: rootQyuiBarPage.t.headerHeight
        opacity: rootQyuiBarPage.entrance.shown(0)

        Text {
            id: modeLabel

            // The page title is on the left, drawn by the window.
            x: 110
            anchors.verticalCenter: parent.verticalCenter
            text: "Start mode"
            color: rootQyuiBarPage.t.secondaryTextColor
            font.pixelSize: rootQyuiBarPage.t.bodyPixelSize
        }

        Components.QySegmented {
            id: modePicker

            anchors {
                left: modeLabel.right
                leftMargin: 12
                verticalCenter: parent.verticalCenter
            }
            tokens: rootQyuiBarPage.t
            options: rootQyuiBarPage.modeService ? rootQyuiBarPage.modeService.validModes : []
            current: rootQyuiBarPage.modeService ? rootQyuiBarPage.modeService.savedMode : ""
            onPicked: option => rootQyuiBarPage.modeService.saveMode(option)
        }

        Text {
            id: positionLabel

            anchors {
                left: modePicker.right
                leftMargin: 24
                verticalCenter: parent.verticalCenter
            }
            text: "Position"
            color: rootQyuiBarPage.t.secondaryTextColor
            font.pixelSize: rootQyuiBarPage.t.bodyPixelSize
        }

        // Top is the default, so picking it drops the key instead of writing it.
        Components.QySegmented {
            id: positionPicker

            anchors {
                left: positionLabel.right
                leftMargin: 12
                verticalCenter: parent.verticalCenter
            }
            tokens: rootQyuiBarPage.t
            options: ["top", "bottom"]
            current: rootQyuiBarPage.theme.modules.bar.position
            onPicked: option => option === "top" ? rootQyuiBarPage.theme.config.unset("bar.position") : rootQyuiBarPage.theme.config.set("bar.position", option)
        }

        Text {
            anchors {
                left: positionPicker.right
                leftMargin: 12
                right: resetButton.left
                rightMargin: 12
                verticalCenter: parent.verticalCenter
            }
            visible: rootQyuiBarPage.modeService && rootQyuiBarPage.modeService.mode !== rootQyuiBarPage.modeService.savedMode
            text: rootQyuiBarPage.modeService ? "running " + rootQyuiBarPage.modeService.mode + " for now" : ""
            color: rootQyuiBarPage.t.secondaryTextColor
            font.pixelSize: rootQyuiBarPage.t.metaPixelSize
            elide: Text.ElideRight
        }

        Components.QyButton {
            id: resetButton

            anchors {
                right: parent.right
                verticalCenter: parent.verticalCenter
            }
            tokens: rootQyuiBarPage.t
            text: "Reset layout"
            enabled: rootQyuiBarPage.layoutService !== null
            onClicked: rootQyuiBarPage.layoutService.reset()
        }
    }

    // The columns' backgrounds: first these, then the highlight, then the rows.
    Repeater {
        model: rootQyuiBarPage.slotNames

        Rectangle {
            required property string modelData
            required property int index

            x: index * (rootQyuiBarPage.columnWidth + rootQyuiBarPage.t.columnSpacing)
            y: columnRow.y + rootQyuiBarPage.entrance.rise(index)
            width: rootQyuiBarPage.columnWidth
            height: rootQyuiBarPage.columnHeight(index)
            radius: rootQyuiBarPage.t.columnRadius
            color: rootQyuiBarPage.t.columnColor
            border.width: 1
            border.color: rootQyuiBarPage.dropSlot === modelData ? rootQyuiBarPage.t.accentColor : rootQyuiBarPage.t.borderColor
            opacity: rootQyuiBarPage.entrance.shown(index)
            scale: rootQyuiBarPage.entrance.scale(index)
        }
    }

    Components.QyGlide {
        readonly property var column: columns.count > 0 ? columns.itemAt(rootQyuiBarPage.selectedSlot) : null
        readonly property real rowY: column ? column.rowTop(rootQyuiBarPage.slots[column.slot].indexOf(rootQyuiBarPage.selectedId)) : 0

        tokens: rootQyuiBarPage.t
        width: rootQyuiBarPage.columnWidth - rootQyuiBarPage.t.columnPadding * 2
        targetX: rootQyuiBarPage.selectedSlot * (rootQyuiBarPage.columnWidth + rootQyuiBarPage.t.columnSpacing) + rootQyuiBarPage.t.columnPadding
        targetY: columnRow.y + rowY
        // Scrolled out of its column: gone rather than floating over the title.
        opacity: column && rowY >= rootQyuiBarPage.t.columnTitleHeight && rowY + rowHeight <= column.height ? Math.pow(rootQyuiBarPage.entrance.local(rootQyuiBarPage.selectedSlot), 3) : 0
    }

    Row {
        id: columnRow

        anchors {
            left: parent.left
            right: parent.right
            top: modeRow.bottom
            topMargin: rootQyuiBarPage.t.sectionSpacing
            bottom: parent.bottom
        }
        spacing: rootQyuiBarPage.t.columnSpacing

        Repeater {
            id: columns

            model: rootQyuiBarPage.slotNames

            Item {
                id: slotColumn

                required property string modelData
                required property int index
                readonly property string slot: modelData

                function mapToContent(columnY) {
                    return columnY - cardFlick.y + cardFlick.contentY;
                }

                function rowTop(row) {
                    return cardFlick.y - cardFlick.contentY + row * (rootQyuiBarPage.t.cardHeight + rootQyuiBarPage.t.cardSpacing);
                }

                width: rootQyuiBarPage.columnWidth
                height: rootQyuiBarPage.columnHeight(index)
                opacity: rootQyuiBarPage.entrance.shown(index)
                scale: rootQyuiBarPage.entrance.scale(index)
                transform: Translate {
                    y: rootQyuiBarPage.entrance.rise(slotColumn.index)
                }

                Text {
                    id: slotTitle

                    x: rootQyuiBarPage.t.columnPadding + rootQyuiBarPage.t.cardPadding
                    height: rootQyuiBarPage.t.columnTitleHeight + rootQyuiBarPage.t.columnPadding
                    verticalAlignment: Text.AlignVCenter
                    text: slotColumn.slot.charAt(0).toUpperCase() + slotColumn.slot.slice(1)
                    color: rootQyuiBarPage.t.secondaryTextColor
                    font.pixelSize: rootQyuiBarPage.t.headingPixelSize
                    font.weight: Font.DemiBold
                }

                Flickable {
                    id: cardFlick

                    anchors {
                        left: parent.left
                        right: parent.right
                        top: slotTitle.bottom
                        bottom: parent.bottom
                        leftMargin: rootQyuiBarPage.t.columnPadding
                        rightMargin: rootQyuiBarPage.t.columnPadding
                        bottomMargin: rootQyuiBarPage.t.columnPadding
                    }
                    clip: true
                    contentHeight: cardColumn.height
                    interactive: rootQyuiBarPage.dragId.length === 0
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: cardColumn

                        width: cardFlick.width
                        spacing: rootQyuiBarPage.t.cardSpacing

                        Repeater {
                            model: rootQyuiBarPage.slots[slotColumn.slot]

                            QyuiPillCard {
                                required property string modelData

                                width: cardColumn.width
                                tokens: rootQyuiBarPage.t
                                pillId: modelData
                                label: rootQyuiBarPage.catalog[modelData].label
                                icon: rootQyuiBarPage.catalog[modelData].icon
                                waiting: rootQyuiBarPage.statusOf(modelData).length > 0
                                hideable: rootQyuiBarPage.canHide(modelData)
                                enabledPill: !rootQyuiBarPage.canHide(modelData) || rootQyuiBarPage.pillState.isVisible(modelData)
                                pinned: rootQyuiBarPage.canHide(modelData) && rootQyuiBarPage.pillState.isPinned(modelData)
                                selected: rootQyuiBarPage.selectedId === modelData
                                dragged: rootQyuiBarPage.dragId === modelData

                                onSelectRequested: rootQyuiBarPage.selectedId = modelData
                                onEnableToggled: rootQyuiBarPage.pillState.toggle(modelData)
                                // The card sends dragMoved right after this, which sets the position.
                                onDragStarted: rootQyuiBarPage.dragId = modelData
                                onDragMoved: (sceneX, sceneY) => {
                                    const point = rootQyuiBarPage.mapFromItem(null, sceneX, sceneY);

                                    rootQyuiBarPage.dragX = point.x;
                                    rootQyuiBarPage.dragY = point.y;
                                    rootQyuiBarPage.updateDrop();
                                }
                                onDragFinished: rootQyuiBarPage.finishDrag()
                            }
                        }
                    }

                    Rectangle {
                        visible: rootQyuiBarPage.dropSlot === slotColumn.slot
                        width: cardColumn.width
                        height: rootQyuiBarPage.t.dropMarkerHeight
                        radius: height / 2
                        y: Math.max(0, rootQyuiBarPage.dropIndex * (rootQyuiBarPage.t.cardHeight + rootQyuiBarPage.t.cardSpacing) - (rootQyuiBarPage.t.cardSpacing + height) / 2)
                        color: rootQyuiBarPage.t.accentColor
                    }
                }
            }
        }
    }

    Rectangle {
        id: detail

        readonly property string pill: rootQyuiBarPage.selectedId
        readonly property var info: rootQyuiBarPage.catalog[pill] || ({})
        readonly property bool hideable: rootQyuiBarPage.canHide(pill)

        anchors {
            left: parent.left
            bottom: parent.bottom
        }
        width: rootQyuiBarPage.columnWidth * 2 + rootQyuiBarPage.t.columnSpacing
        height: rootQyuiBarPage.t.detailHeight
        radius: rootQyuiBarPage.t.columnRadius
        color: rootQyuiBarPage.t.columnColor
        border.width: 1
        border.color: rootQyuiBarPage.t.borderColor
        opacity: rootQyuiBarPage.entrance.shown(3)
        scale: rootQyuiBarPage.entrance.scale(3)
        transform: Translate {
            y: rootQyuiBarPage.entrance.rise(3)
        }

        Text {
            id: detailIcon

            x: 26
            y: 22
            width: 54
            text: detail.info.icon || ""
            color: rootQyuiBarPage.t.accentColor
            font.family: rootQyuiBarPage.t.iconFontFamily
            font.pixelSize: 36
        }

        Text {
            id: detailName

            anchors {
                left: detailIcon.right
                verticalCenter: detailIcon.verticalCenter
            }
            text: detail.info.label || ""
            color: rootQyuiBarPage.t.primaryTextColor
            font.pixelSize: rootQyuiBarPage.t.namePixelSize
            font.weight: Font.DemiBold
        }

        Text {
            anchors {
                left: detailName.right
                leftMargin: 14
                right: switches.left
                rightMargin: 14
                baseline: detailName.baseline
            }
            text: rootQyuiBarPage.statusOf(detail.pill)
            color: rootQyuiBarPage.t.faintTextColor
            font.pixelSize: rootQyuiBarPage.t.bodyPixelSize
            elide: Text.ElideRight
        }

        Text {
            id: detailAbout

            anchors {
                left: detailName.left
                right: switches.left
                rightMargin: 24
                top: detailIcon.bottom
                topMargin: 12
            }
            text: detail.info.about || ""
            color: rootQyuiBarPage.t.secondaryTextColor
            font.pixelSize: rootQyuiBarPage.t.bodyPixelSize
            lineHeight: 1.2
            wrapMode: Text.WordWrap
        }

        Column {
            id: switches

            anchors {
                right: parent.right
                rightMargin: 26
                top: parent.top
                topMargin: 30
            }
            width: 140
            spacing: 16
            visible: detail.hideable

            Repeater {
                model: [{ label: "On the bar", pin: false }, { label: "Pinned", pin: true }]

                Item {
                    id: switchRow

                    required property var modelData

                    width: switches.width
                    height: rootQyuiBarPage.t.switchHeight

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: switchRow.modelData.label
                        color: rootQyuiBarPage.t.secondaryTextColor
                        font.pixelSize: rootQyuiBarPage.t.bodyPixelSize
                    }

                    Components.QySwitch {
                        anchors.right: parent.right
                        tokens: rootQyuiBarPage.t
                        checked: detail.hideable && (switchRow.modelData.pin ? rootQyuiBarPage.pillState.isPinned(detail.pill) : rootQyuiBarPage.pillState.isVisible(detail.pill))
                        onToggled: switchRow.modelData.pin ? rootQyuiBarPage.pillState.togglePinned(detail.pill) : rootQyuiBarPage.pillState.toggle(detail.pill)
                    }
                }
            }
        }

        // Vitals is the one pill with settings of its own, so far.
        Flow {
            anchors {
                left: detailName.left
                right: parent.right
                rightMargin: 26
                bottom: parent.bottom
                bottomMargin: 20
            }
            visible: detail.pill === "vitals" && rootQyuiBarPage.vitals !== null
            spacing: 14

            Repeater {
                model: rootQyuiBarPage.vitals ? rootQyuiBarPage.vitals.knownIndicators : []

                Row {
                    id: indicatorRow

                    required property string modelData

                    spacing: 6

                    Components.QySwitch {
                        anchors.verticalCenter: parent.verticalCenter
                        tokens: rootQyuiBarPage.t
                        checked: rootQyuiBarPage.vitals.isEnabled(indicatorRow.modelData)
                        onToggled: rootQyuiBarPage.vitals.toggleIndicator(indicatorRow.modelData)
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: indicatorRow.modelData
                        color: rootQyuiBarPage.t.primaryTextColor
                        font.pixelSize: rootQyuiBarPage.t.metaPixelSize
                    }
                }
            }
        }

        Text {
            anchors {
                left: detailName.left
                right: parent.right
                rightMargin: 26
                bottom: parent.bottom
                bottomMargin: 20
            }
            visible: detail.pill !== "vitals"
            text: detail.hideable ? "Arrows select, Shift+arrows move, Space shows or hides, P pins. A pinned pill stays full size in collapsed mode." : "Arrows select, Shift+arrows move."
            color: rootQyuiBarPage.t.faintTextColor
            font.pixelSize: rootQyuiBarPage.t.metaPixelSize
            wrapMode: Text.WordWrap
        }
    }

    // The card under the pointer. Not interactive: the original keeps the mouse grab.
    Rectangle {
        visible: rootQyuiBarPage.dragId.length > 0
        x: rootQyuiBarPage.dragX - width / 2
        y: rootQyuiBarPage.dragY - height / 2
        z: 10
        width: rootQyuiBarPage.t.dragGhostWidth
        height: rootQyuiBarPage.t.cardHeight
        radius: rootQyuiBarPage.t.cardRadius
        color: rootQyuiBarPage.t.ghostColor
        border.width: 1
        border.color: rootQyuiBarPage.t.accentColor

        Text {
            anchors.centerIn: parent
            text: rootQyuiBarPage.dragId.length > 0 ? rootQyuiBarPage.catalog[rootQyuiBarPage.dragId].icon + "  " + rootQyuiBarPage.catalog[rootQyuiBarPage.dragId].label : ""
            color: rootQyuiBarPage.t.primaryTextColor
            font.family: rootQyuiBarPage.t.iconFontFamily
            font.pixelSize: rootQyuiBarPage.t.bodyPixelSize
        }
    }
}
