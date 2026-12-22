import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../../../components" as Components

// The power menu, in two shapes. Sidebar: a card at the right edge, a soft highlight
// gliding between the rows. Full screen (Ctrl+Alt+Del): the journal's family, the
// wallpaper blurred, the time and uptime, and a card per action.
// Actions you cannot take back ask first, inside their own row or card, Cancel chosen.
PanelWindow {
    id: rootPowerPanel

    required property QtObject theme
    required property QtObject service
    // Fixed for the life of the window: the controller picks the shape when it opens.
    required property bool fullscreen
    property bool open: false

    signal actionRequested(string action)
    signal closeRequested

    readonly property QtObject pt: theme.modules.bar.power
    property var pendingAction: null
    property int selectedActionIndex: 0
    property int selectedConfirmIndex: 0
    property real presence: 0

    readonly property var actions: [
        {
            icon: "system-lock-screen-symbolic",
            label: "Lock",
            action: "lock",
            destructive: false,
            does: "The screen locks. Everything stays open."
        },
        {
            icon: "system-log-out-symbolic",
            label: "Log out",
            action: "logout",
            destructive: true,
            does: "Closes every app and ends the session."
        },
        {
            icon: "media-playback-pause-symbolic",
            label: "Suspend",
            action: "suspend",
            destructive: true,
            does: "Sleeps. Your apps wait in memory."
        },
        {
            icon: "system-reboot-symbolic",
            label: "Reboot",
            action: "reboot",
            destructive: true,
            does: "Closes everything and starts again."
        },
        {
            icon: "system-shutdown-symbolic",
            label: "Power off",
            action: "poweroff",
            destructive: true,
            does: "Closes everything and turns off."
        }
    ]

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    // The sidebar card is opaque enough for the shared blur rule; the full-screen page
    // blurs the wallpaper itself, so it must not be blurred again.
    WlrLayershell.namespace: fullscreen ? "qreep-power" : "qreep-blurred-power"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: open ? null : passThrough

    // While it leaves, clicks and the keyboard go to whatever is underneath.
    Region {
        id: passThrough
    }

    // The first frame is empty on purpose, or there is nothing to fade from.
    Component.onCompleted: {
        keys.forceActiveFocus();
        Qt.callLater(() => presence = open ? 1 : 0);
    }
    onOpenChanged: presence = open ? 1 : 0

    Behavior on presence {
        NumberAnimation {
            duration: rootPowerPanel.open ? rootPowerPanel.pt.enterDuration : rootPowerPanel.pt.exitDuration
        }
    }

    // Slots, earliest first. Sidebar: the five rows. Full screen: the time, five cards,
    // the footer.
    readonly property Components.QreepEntrance entrance: Components.QreepEntrance {
        presence: rootPowerPanel.presence
        leaving: !rootPowerPanel.open
        slots: rootPowerPanel.fullscreen ? 7 : 5
    }

    // --- what the keys and clicks do -----------------------------------------------------
    function requestAction(action) {
        if (!action.destructive) {
            actionRequested(action.action);
            closeRequested();
            return;
        }
        pendingAction = action;
        selectedConfirmIndex = 0;
    }

    function confirmPendingAction() {
        if (pendingAction === null)
            return;
        actionRequested(pendingAction.action);
        closeRequested();
    }

    function cancelPendingAction() {
        pendingAction = null;
        selectedConfirmIndex = 0;
    }

    function choose(index) {
        if (pendingAction === null)
            selectedActionIndex = index;
    }

    function moveActionSelection(step) {
        selectedActionIndex = (selectedActionIndex + step + actions.length) % actions.length;
    }

    function activateSelection() {
        if (pendingAction === null) {
            requestAction(actions[selectedActionIndex]);
        } else if (selectedConfirmIndex === 0) {
            cancelPendingAction();
        } else {
            confirmPendingAction();
        }
    }

    function handlePanelKey(event) {
        const asking = pendingAction !== null;

        switch (event.key) {
        case Qt.Key_Up:
        case Qt.Key_Down:
            if (asking)
                selectedConfirmIndex = 1 - selectedConfirmIndex;
            else
                moveActionSelection(event.key === Qt.Key_Up ? -1 : 1);
            break;
        case Qt.Key_Left:
        case Qt.Key_Right:
        case Qt.Key_Tab:
            if (asking)
                selectedConfirmIndex = 1 - selectedConfirmIndex;
            else if (fullscreen)
                moveActionSelection(event.key === Qt.Key_Left ? -1 : 1);
            else
                return;
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
        case Qt.Key_Space:
            activateSelection();
            break;
        case Qt.Key_Escape:
            if (asking)
                cancelPendingAction();
            else
                closeRequested();
            break;
        default:
            return;
        }
        event.accepted = true;
    }

    Item {
        id: keys

        focus: true
        Keys.onPressed: event => rootPowerPanel.handlePanelKey(event)
    }

    // --- pieces both shapes use ----------------------------------------------------------

    // --- full screen: the backdrop --------------------------------------------------------
    FileView {
        id: wallpaperFile

        path: rootPowerPanel.fullscreen ? rootPowerPanel.theme.modules.wallpaper.currentWallpaperFile : ""
        blockLoading: true
        printErrors: false
    }

    Image {
        id: wallpaper

        anchors.fill: parent
        source: rootPowerPanel.fullscreen && wallpaperFile.text().trim().length > 0 ? "file://" + wallpaperFile.text().trim() : ""
        cache: false
        sourceSize.width: 480
        fillMode: Image.PreserveAspectCrop
        visible: false
    }

    MultiEffect {
        visible: rootPowerPanel.fullscreen
        anchors.fill: parent
        source: wallpaper
        opacity: rootPowerPanel.entrance.backdrop()
        blurEnabled: true
        blur: 1
        blurMax: 48
        autoPaddingEnabled: false
    }

    Rectangle {
        visible: rootPowerPanel.fullscreen
        anchors.fill: parent
        color: rootPowerPanel.pt.scrimColor
        opacity: rootPowerPanel.entrance.backdrop()
    }

    // A click beside the menu closes it.
    MouseArea {
        anchors.fill: parent
        onClicked: rootPowerPanel.closeRequested()
    }

    // --- sidebar ---------------------------------------------------------------------------
    Rectangle {
        id: sidebar

        visible: !rootPowerPanel.fullscreen
        // Hangs from the bar, on whichever edge the bar sits.
        readonly property QtObject bar: rootPowerPanel.theme.modules.bar
        readonly property real fromBar: bar.height + bar.topPadding + rootPowerPanel.pt.sidebarMargin

        anchors.right: parent.right
        anchors.rightMargin: rootPowerPanel.pt.sidebarMargin
        anchors.top: bar.atBottom ? undefined : parent.top
        anchors.topMargin: fromBar
        anchors.bottom: bar.atBottom ? parent.bottom : undefined
        anchors.bottomMargin: fromBar
        width: rootPowerPanel.pt.sidebarWidth
        height: rows.implicitHeight + rootPowerPanel.pt.sidebarPadding * 2
        radius: rootPowerPanel.pt.sidebarRadius
        color: rootPowerPanel.pt.sidebarColor
        border.width: 1
        border.color: rootPowerPanel.pt.borderColor
        opacity: rootPowerPanel.entrance.backdrop()
        // Drops out of the bar, and goes back into it.
        transform: Translate {
            y: (1 - rootPowerPanel.entrance.backdrop()) * rootPowerPanel.pt.sidebarTravel * (sidebar.bar.atBottom ? 1 : -1)
        }

        Behavior on height {
            NumberAnimation {
                duration: 240
                easing.type: Easing.OutCubic
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: mouse => mouse.accepted = true
        }

        // The highlight: one shape that glides to the chosen row and grows with it.
        Rectangle {
            id: glide

            readonly property Item target: rowRepeater.count > rootPowerPanel.selectedActionIndex ? rowRepeater.itemAt(rootPowerPanel.selectedActionIndex) : null

            x: rows.x
            width: rows.width
            y: target ? rows.y + target.y : 0
            height: target ? target.height : 0
            radius: rootPowerPanel.pt.rowRadius
            color: rootPowerPanel.pendingAction ? Qt.alpha(rootPowerPanel.pt.askColor, 0.14) : rootPowerPanel.pt.glideColor
            opacity: rootPowerPanel.entrance.shown(rootPowerPanel.selectedActionIndex)

            Behavior on y {
                SpringAnimation {
                    spring: rootPowerPanel.pt.glideSpring
                    damping: rootPowerPanel.pt.glideDamping
                }
            }

            Behavior on height {
                NumberAnimation {
                    duration: 240
                    easing.type: Easing.OutCubic
                }
            }

            Behavior on color {
                ColorAnimation {
                    duration: 200
                }
            }
        }

        Column {
            id: rows

            anchors.fill: parent
            anchors.margins: rootPowerPanel.pt.sidebarPadding
            spacing: rootPowerPanel.pt.rowSpacing

            Repeater {
                id: rowRepeater

                model: rootPowerPanel.actions

                Item {
                    id: row

                    required property var modelData
                    required property int index

                    readonly property bool chosen: rootPowerPanel.selectedActionIndex === index
                    readonly property bool asking: rootPowerPanel.pendingAction !== null && rootPowerPanel.pendingAction.action === modelData.action

                    width: rows.width
                    height: rootPowerPanel.pt.rowHeight + (asking ? 48 : 0)
                    clip: true
                    opacity: rootPowerPanel.entrance.shown(index) * (rootPowerPanel.pendingAction && !asking ? 0.4 : 1)
                    transform: Translate {
                        x: rootPowerPanel.entrance.rise(row.index)
                    }

                    Behavior on height {
                        NumberAnimation {
                            duration: 240
                            easing.type: Easing.OutCubic
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: rootPowerPanel.choose(row.index)
                        onClicked: if (!row.asking)
                            rootPowerPanel.requestAction(row.modelData)
                    }

                    PowerIconRing {
                        pt: rootPowerPanel.pt
                        id: rowRing

                        x: 12
                        y: (rootPowerPanel.pt.rowHeight - height) / 2
                        width: rootPowerPanel.pt.rowIconRing
                        icon: row.modelData.icon
                        iconSize: rootPowerPanel.pt.rowIconSize
                        chosen: row.chosen
                        tone: row.asking ? rootPowerPanel.pt.askColor : rootPowerPanel.pt.accentColor
                    }

                    Column {
                        anchors.left: rowRing.right
                        anchors.leftMargin: 14
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        y: (rootPowerPanel.pt.rowHeight - height) / 2
                        spacing: 2

                        Text {
                            text: row.asking ? row.modelData.label + " now?" : row.modelData.label
                            color: rootPowerPanel.pt.textColor
                            font.pixelSize: rootPowerPanel.pt.labelPixelSize
                            font.weight: Font.DemiBold
                        }

                        Text {
                            width: parent.width
                            text: row.modelData.does
                            color: rootPowerPanel.pt.dimColor
                            font.pixelSize: rootPowerPanel.pt.smallPixelSize
                            elide: Text.ElideRight
                        }
                    }

                    PowerChoices {
                        panel: rootPowerPanel
                        visible: row.asking
                        x: rowRing.x + rowRing.width + 14
                        y: rootPowerPanel.pt.rowHeight - 4
                    }
                }
            }
        }
    }

    // --- full screen: the page -----------------------------------------------------------
    SystemClock {
        id: clock

        enabled: rootPowerPanel.fullscreen
        precision: SystemClock.Minutes
    }

    FileView {
        id: uptimeFile

        path: rootPowerPanel.fullscreen ? "/proc/uptime" : ""
        blockLoading: true
        printErrors: false
    }

    Column {
        id: page

        visible: rootPowerPanel.fullscreen
        anchors.centerIn: parent
        spacing: 56
        scale: Math.min(1, (rootPowerPanel.width - rootPowerPanel.pt.pageMargin * 2) / Math.max(1, implicitWidth))

        // The time, and how long the machine has been up.
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            opacity: rootPowerPanel.entrance.shown(0)
            transform: Translate {
                y: -rootPowerPanel.entrance.rise(0) / 2
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatTime(clock.date, "HH:mm")
                color: rootPowerPanel.pt.accentColor
                font.pixelSize: rootPowerPanel.pt.clockPixelSize
                font.weight: Font.Light
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: rootPowerPanel.uptimeText()
                color: rootPowerPanel.pt.dimColor
                font.pixelSize: rootPowerPanel.pt.captionPixelSize
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: rootPowerPanel.pt.cardGap

            Repeater {
                model: rootPowerPanel.actions

                Item {
                    id: card

                    required property var modelData
                    required property int index

                    readonly property bool chosen: rootPowerPanel.selectedActionIndex === index
                    readonly property bool asking: rootPowerPanel.pendingAction !== null && rootPowerPanel.pendingAction.action === modelData.action

                    width: rootPowerPanel.pt.cardWidth
                    height: rootPowerPanel.pt.cardHeight
                    opacity: rootPowerPanel.entrance.shown(1 + index)
                    scale: rootPowerPanel.entrance.scale(1 + index)
                    transform: Translate {
                        y: rootPowerPanel.entrance.rise(1 + card.index)
                    }

                    // The entrance drives the outer item every frame; being chosen animates
                    // this one, so the two never fight over one property.
                    Rectangle {
                        id: face

                        anchors.fill: parent
                        radius: rootPowerPanel.pt.cardRadius
                        color: rootPowerPanel.pt.cardColor
                        border.width: card.chosen ? 1.5 : 1
                        border.color: card.asking ? rootPowerPanel.pt.askColor : card.chosen ? Qt.alpha(rootPowerPanel.pt.accentColor, 0.7) : rootPowerPanel.pt.borderColor
                        scale: card.chosen ? rootPowerPanel.pt.cardChosenScale : 1
                        opacity: rootPowerPanel.pendingAction && !card.asking ? 0.4 : 1

                        Behavior on scale {
                            SpringAnimation {
                                spring: rootPowerPanel.pt.glideSpring
                                damping: rootPowerPanel.pt.glideDamping
                            }
                        }

                        Behavior on opacity {
                            NumberAnimation {
                                duration: 200
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: rootPowerPanel.choose(card.index)
                            onClicked: if (!card.asking)
                                rootPowerPanel.requestAction(card.modelData)
                        }

                        Column {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.top: parent.top
                            anchors.topMargin: 34
                            width: parent.width - 36
                            spacing: 10

                            PowerIconRing {
                                pt: rootPowerPanel.pt
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: rootPowerPanel.pt.cardIconRing
                                icon: card.modelData.icon
                                iconSize: rootPowerPanel.pt.cardIconSize
                                chosen: card.chosen
                                tone: card.asking ? rootPowerPanel.pt.askColor : rootPowerPanel.pt.accentColor
                            }

                            Item {
                                width: 1
                                height: 6
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: card.asking ? card.modelData.label + " now?" : card.modelData.label
                                color: rootPowerPanel.pt.textColor
                                font.pixelSize: rootPowerPanel.pt.namePixelSize
                                font.weight: Font.DemiBold
                            }

                            Text {
                                visible: !card.asking
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                text: card.modelData.does
                                color: rootPowerPanel.pt.dimColor
                                font.pixelSize: rootPowerPanel.pt.smallPixelSize + 1
                                wrapMode: Text.Wrap
                            }

                            PowerChoices {
                        panel: rootPowerPanel
                                visible: card.asking
                                anchors.horizontalCenter: parent.horizontalCenter
                            }
                        }
                    }
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            opacity: rootPowerPanel.entrance.shown(6)
            text: rootPowerPanel.pendingAction ? "←→ choose   Enter answer   Esc back" : "←→ choose   Enter do it   Esc close"
            color: rootPowerPanel.pt.dimColor
            font.pixelSize: rootPowerPanel.pt.footerPixelSize
        }
    }

    // "up 5 h 12 min · since Monday 08:12"
    function uptimeText() {
        const seconds = Number(String(uptimeFile.text()).split(" ")[0]);

        if (!(seconds > 0))
            return "";
        const minutes = Math.floor(seconds / 60);
        const days = Math.floor(minutes / 1440);
        const hours = Math.floor(minutes % 1440 / 60);
        const parts = days > 0 ? [days + (days === 1 ? " day" : " days"), hours + " h"] : hours > 0 ? [hours + " h", minutes % 60 + " min"] : [minutes % 60 + " min"];
        const booted = new Date(clock.date.getTime() - seconds * 1000);
        const sameDay = booted.toDateString() === clock.date.toDateString();

        return "up " + parts.join(" ") + "  ·  since " + (sameDay ? "" : Qt.formatDate(booted, "dddd") + " ") + Qt.formatTime(booted, "HH:mm");
    }
}
