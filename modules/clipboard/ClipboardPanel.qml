import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../components" as Components
import "ClipboardDeck.js" as Deck

// The clipboard as a hand of cards along the bottom of the screen: the selected one
// big and lifted, older ones smaller and overlapping as they go back in time, a thread
// under them marking now, today, yesterday. Typing searches (the letters show large
// above the deck); there is no search box to aim at. Whatever is behind stays in view,
// because that is where the paste goes.
PanelWindow {
    id: rootClipboardPanel

    required property QtObject theme
    required property QtObject service
    required property bool panelOpen

    readonly property QtObject ct: theme.modules.clipboard
    readonly property var entries: service.filteredEntries
    readonly property int selected: service.selectedIndex
    readonly property var places: Deck.layout(entries.length, selected, {
            width: width,
            cardWidth: ct.cardWidth,
            margin: ct.deckMargin,
            focus: ct.deckFocus,
            shrink: ct.deckShrink,
            minScale: ct.deckMinScale,
            overlap: ct.deckOverlap,
            gap: ct.deckGap,
            sink: ct.deckSink,
            maxSink: ct.deckMaxSink,
            tilt: ct.deckTilt,
            maxTilt: ct.deckMaxTilt,
            fadeFrom: ct.deckFadeFrom,
            fadeTo: ct.deckFadeTo
        })
    // The selected card's top, for what floats above the deck.
    readonly property real deckTop: height - ct.deckBottom - ct.cardHeight * ct.selectedScale
    property real presence: 0
    // False until the first layout, so the cards do not slide in from the corner.
    property bool settled: false
    property real now: Date.now()
    // F1 sheet. Esc closes it before anything else.
    property bool shortcutsOpen: false
    // Ctrl+Shift+D: the "forget everything?" dialog, and whether pins go too.
    property bool clearAsking: false
    property bool clearPins: false
    readonly property int pinCount: service.entries.filter(entry => entry.pinHash).length
    // Ctrl+1 … Ctrl+5.
    readonly property var filterKeys: ["pins", "image", "text", "code", "color"]
    readonly property var filterNames: ({
            pins: "pins",
            image: "images",
            text: "text",
            code: "code",
            color: "colours"
        })
    readonly property var shortcuts: [
        { keys: "type", action: "Search" },
        { keys: "← →  Tab  wheel", action: "Move along the deck" },
        { keys: "Home  End", action: "Newest, oldest" },
        { keys: "Enter  click", action: "Copy it back to the clipboard" },
        { keys: "Ctrl+S  Alt+S", action: "Pin / unpin" },
        { keys: "Shift+Delete", action: "Delete (a pin: unpin)" },
        { keys: "Ctrl+Shift+D", action: "Forget the whole history (asks first)" },
        { keys: "Ctrl+1", action: "Pins only" },
        { keys: "Ctrl+2 … Ctrl+5", action: "Images, text, code, colours" },
        { keys: "Backspace", action: "Take back a letter" },
        { keys: "Esc", action: "Close this sheet, clear the search, close" }
    ]

    signal closeRequested
    signal restoreRequested(int index)

    implicitWidth: screen.width
    implicitHeight: screen.height
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    // While it leaves, clicks go through.
    mask: panelOpen ? null : passThrough

    WlrLayershell.namespace: "qreep-blurred-clipboard"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: panelOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Region {
        id: passThrough
    }

    // Slots: what floats above the deck, then the cards by their distance from the
    // selected one, so the deck opens out from the middle.
    readonly property Components.QreepEntrance entrance: Components.QreepEntrance {
        presence: rootClipboardPanel.presence
        leaving: !rootClipboardPanel.panelOpen
        slots: 10
    }

    Behavior on presence {
        NumberAnimation {
            duration: rootClipboardPanel.panelOpen ? rootClipboardPanel.ct.enterDuration : rootClipboardPanel.ct.exitDuration
        }
    }

    Component.onCompleted: {
        keys.forceActiveFocus();
        Qt.callLater(() => {
            presence = panelOpen ? 1 : 0;
            settled = true;
        });
    }

    onPanelOpenChanged: {
        presence = panelOpen ? 1 : 0;
        if (panelOpen) {
            now = Date.now();
            keys.forceActiveFocus();
        } else {
            shortcutsOpen = false;
            clearAsking = false;
        }
    }

    // --- the floor the deck stands in: a shadow rising from the bottom edge ---
    Rectangle {
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        height: rootClipboardPanel.height - rootClipboardPanel.deckTop + 200
        opacity: rootClipboardPanel.entrance.backdrop()
        gradient: Gradient {
            GradientStop {
                position: 0
                color: "transparent"
            }

            GradientStop {
                position: 1
                color: rootClipboardPanel.ct.floorColor
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: rootClipboardPanel.closeRequested()
        onWheel: wheel => {
            const step = wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.angleDelta.x;

            if (step !== 0)
                rootClipboardPanel.service.moveSelection(step < 0 ? 1 : -1);
        }
    }

    // --- what you typed, large, above the deck, on a blurred pill ---
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: rootClipboardPanel.deckTop - height - 40
        width: queryColumn.implicitWidth + rootClipboardPanel.ct.pillPadding * 2 + 12
        height: queryColumn.implicitHeight + rootClipboardPanel.ct.pillPadding * 2
        radius: Math.min(height / 2, rootClipboardPanel.ct.cardRadius + 8)
        color: rootClipboardPanel.ct.pillColor
        border.width: 1
        border.color: rootClipboardPanel.ct.borderColor
        opacity: rootClipboardPanel.entrance.shown(0)
        transform: Translate {
            y: -rootClipboardPanel.entrance.rise(0) / 2
        }

        Behavior on width {
            NumberAnimation {
                duration: rootClipboardPanel.ct.selectDuration
                easing.type: Easing.OutCubic
            }
        }

        Behavior on height {
            NumberAnimation {
                duration: rootClipboardPanel.ct.selectDuration
                easing.type: Easing.OutCubic
            }
        }

        Column {
            id: queryColumn

            anchors.centerIn: parent
            spacing: 6

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: rootClipboardPanel.service.searchText.length > 0
                text: rootClipboardPanel.service.searchText
                textFormat: Text.PlainText
                color: rootClipboardPanel.ct.primaryTextColor
                font.pixelSize: rootClipboardPanel.ct.queryPixelSize
                font.weight: Font.Light
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: rootClipboardPanel.statusText()
                textFormat: Text.PlainText
                color: rootClipboardPanel.service.error.length > 0 ? rootClipboardPanel.ct.errorColor : rootClipboardPanel.ct.secondaryTextColor
                font.pixelSize: rootClipboardPanel.ct.bodyPixelSize
            }
        }
    }

    // --- the thread under the cards, with the stretches of time marked on it ---
    Canvas {
        id: thread

        anchors.fill: parent
        opacity: rootClipboardPanel.entrance.shown(1)

        FrameAnimation {
            running: rootClipboardPanel.panelOpen && rootClipboardPanel.visible
            onTriggered: thread.requestPaint()
        }

        onPaint: {
            const ctx = getContext("2d");
            const panel = rootClipboardPanel;
            const ct = panel.ct;
            const points = [];
            const thread = ct.threadColor;

            ctx.reset();
            for (let index = 0; index < panel.entries.length; index++) {
                const card = cards.itemAt(index);
                const place = panel.places[index];

                if (!card || !place || place.opacity <= 0)
                    continue;
                points.push({
                    x: card.x + card.width / 2,
                    y: card.y + card.height + 16 + place.distance * 0.6,
                    index: index,
                    fade: place.opacity
                });
            }
            if (points.length === 0)
                return;

            const first = points[0];
            const last = points[points.length - 1];
            const line = ctx.createLinearGradient(first.x - 80, 0, last.x + 80, 0);

            line.addColorStop(0, Qt.rgba(thread.r, thread.g, thread.b, 0));
            line.addColorStop(0.06, thread);
            line.addColorStop(0.94, thread);
            line.addColorStop(1, Qt.rgba(thread.r, thread.g, thread.b, 0));
            ctx.strokeStyle = line;
            ctx.lineWidth = 1.2;
            ctx.beginPath();
            ctx.moveTo(first.x - 80, first.y);
            ctx.lineTo(first.x, first.y);
            for (let i = 1; i < points.length; i++) {
                const a = points[i - 1];
                const b = points[i];
                const mx = (a.x + b.x) / 2;

                ctx.bezierCurveTo(mx, a.y, mx, b.y, b.x, b.y);
            }
            ctx.lineTo(last.x + 80, last.y);
            ctx.stroke();

            // A dot and a word where a new stretch of time begins.
            ctx.font = ct.metaPixelSize + "px sans-serif";
            ctx.textAlign = "center";
            for (const point of points) {
                const stretch = Deck.stretch(panel.entries[point.index], panel.now);
                const before = point.index > 0 ? Deck.stretch(panel.entries[point.index - 1], panel.now) : "";

                if (stretch.length === 0 || stretch === before)
                    continue;
                ctx.globalAlpha = point.fade;
                ctx.fillStyle = stretch === "pinned" ? ct.pinColor : ct.accentColor;
                ctx.beginPath();
                ctx.arc(point.x, point.y, 3.5, 0, Math.PI * 2);
                ctx.fill();
                ctx.fillStyle = ct.secondaryTextColor;
                ctx.fillText(stretch, point.x, point.y + 18);
            }
            ctx.globalAlpha = 1;
        }
    }

    // --- the deck ---
    Repeater {
        id: cards

        model: rootClipboardPanel.entries

        Item {
            id: slot

            required property var modelData
            required property int index

            readonly property var place: rootClipboardPanel.places[index] || ({ x: 0, y: 0, scale: 1, rotation: 0, opacity: 0, z: 0, distance: 99 })
            readonly property bool chosen: index === rootClipboardPanel.selected
            readonly property int entranceSlot: 1 + Math.min(8, place.distance)
            readonly property int previewRevision: rootClipboardPanel.service.imagePreviewRevision

            width: rootClipboardPanel.ct.cardWidth
            height: rootClipboardPanel.ct.cardHeight
            x: place.x - width / 2
            y: rootClipboardPanel.height - rootClipboardPanel.ct.deckBottom - height + place.y
            z: place.z
            transformOrigin: Item.Bottom
            scale: place.scale * (chosen ? rootClipboardPanel.ct.selectedScale : 1) * rootClipboardPanel.entrance.scale(entranceSlot)
            rotation: place.rotation
            opacity: place.opacity * rootClipboardPanel.entrance.shown(entranceSlot)
            visible: opacity > 0.01
            transform: Translate {
                y: rootClipboardPanel.entrance.rise(slot.entranceSlot) * 3
            }

            Behavior on x {
                enabled: rootClipboardPanel.settled

                SpringAnimation {
                    spring: rootClipboardPanel.ct.slideSpring
                    damping: rootClipboardPanel.ct.slideDamping
                    epsilon: 0.5
                }
            }

            Behavior on y {
                enabled: rootClipboardPanel.settled

                NumberAnimation {
                    duration: rootClipboardPanel.ct.selectDuration * 2
                    easing.type: Easing.OutCubic
                }
            }

            Behavior on rotation {
                enabled: rootClipboardPanel.settled

                NumberAnimation {
                    duration: rootClipboardPanel.ct.selectDuration * 2
                    easing.type: Easing.OutCubic
                }
            }

            Behavior on scale {
                enabled: rootClipboardPanel.settled && rootClipboardPanel.presence === 1

                NumberAnimation {
                    duration: rootClipboardPanel.ct.selectDuration
                    easing.type: Easing.OutBack
                    easing.overshoot: 1.6
                }
            }

            ClipboardCard {
                anchors.fill: parent
                theme: rootClipboardPanel.theme
                entry: slot.modelData
                imageSource: rootClipboardPanel.service.imagePreviewSource(slot.modelData.id, slot.previewRevision)
                selected: slot.chosen
                age: Deck.age(slot.modelData.copiedAt, rootClipboardPanel.now)

                onClicked: {
                    rootClipboardPanel.service.setSelection(slot.index);
                    rootClipboardPanel.restoreRequested(slot.index);
                }
                onStarRequested: {
                    rootClipboardPanel.service.setSelection(slot.index);
                    rootClipboardPanel.service.toggleStar(slot.index);
                }
                onDeleteRequested: {
                    rootClipboardPanel.service.setSelection(slot.index);
                    rootClipboardPanel.service.deleteEntry(slot.index);
                }
            }
        }
    }

    // --- Ctrl+Shift+D: forget the history? ---
    Rectangle {
        id: clearDialog

        anchors.horizontalCenter: parent.horizontalCenter
        y: rootClipboardPanel.deckTop - height - 40
        z: 3000
        width: 460
        height: clearColumn.implicitHeight + 48
        visible: opacity > 0.01
        opacity: rootClipboardPanel.clearAsking ? 1 : 0
        scale: rootClipboardPanel.clearAsking ? 1 : 0.94
        radius: rootClipboardPanel.ct.cardRadius
        color: rootClipboardPanel.ct.sheetColor
        border.width: 1
        border.color: rootClipboardPanel.ct.dangerColor

        Behavior on opacity {
            NumberAnimation {
                duration: 140
            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: 180
                easing.type: Easing.OutBack
            }
        }

        MouseArea {
            anchors.fill: parent
        }

        Column {
            id: clearColumn

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: 24
            }
            spacing: 14

            Text {
                text: "Forget the clipboard history?"
                color: rootClipboardPanel.ct.primaryTextColor
                font.pixelSize: 22
                font.weight: Font.Light
            }

            Text {
                width: parent.width
                text: "Everything clipvault keeps goes, not only the cards you see here. There is no undo."
                wrapMode: Text.Wrap
                color: rootClipboardPanel.ct.secondaryTextColor
                font.pixelSize: rootClipboardPanel.ct.bodyPixelSize
                lineHeight: 1.15
            }

            // The pins stay unless you tick this.
            Row {
                visible: rootClipboardPanel.pinCount > 0
                spacing: 10

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 20
                    height: 20
                    radius: 6
                    color: rootClipboardPanel.clearPins ? rootClipboardPanel.ct.dangerColor : "transparent"
                    border.width: 1.5
                    border.color: rootClipboardPanel.clearPins ? rootClipboardPanel.ct.dangerColor : rootClipboardPanel.ct.secondaryTextColor

                    Text {
                        anchors.centerIn: parent
                        visible: rootClipboardPanel.clearPins
                        text: "✓"
                        color: rootClipboardPanel.ct.sheetColor
                        font.pixelSize: 14
                        font.bold: true
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Unpin the " + rootClipboardPanel.pinCount + (rootClipboardPanel.pinCount === 1 ? " pinned entry" : " pinned entries") + " too"
                    color: rootClipboardPanel.ct.primaryTextColor
                    font.pixelSize: rootClipboardPanel.ct.bodyPixelSize + 1
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Space"
                    color: rootClipboardPanel.ct.secondaryTextColor
                    font.pixelSize: rootClipboardPanel.ct.metaPixelSize
                }

                TapHandler {
                    onTapped: rootClipboardPanel.clearPins = !rootClipboardPanel.clearPins
                }
            }

            Item {
                width: 1
                height: 4
            }

            Row {
                anchors.right: parent.right
                spacing: 10

                Repeater {
                    model: [
                        { label: "Cancel", key: "Esc", danger: false },
                        { label: "Forget", key: "Enter", danger: true }
                    ]

                    Rectangle {
                        required property var modelData

                        width: buttonText.implicitWidth + 36
                        height: 36
                        radius: 18
                        color: modelData.danger ? rootClipboardPanel.ct.dangerColor : rootClipboardPanel.ct.keyColor

                        Text {
                            id: buttonText

                            anchors.centerIn: parent
                            text: parent.modelData.label + "   " + parent.modelData.key
                            color: parent.modelData.danger ? rootClipboardPanel.ct.onDangerColor : rootClipboardPanel.ct.primaryTextColor
                            font.pixelSize: rootClipboardPanel.ct.bodyPixelSize
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: parent.modelData.danger ? rootClipboardPanel.confirmClear() : rootClipboardPanel.clearAsking = false
                        }
                    }
                }
            }
        }
    }

    // --- every key, in one place ---
    Item {
        id: keys

        focus: true
        Keys.onPressed: event => rootClipboardPanel.handleKey(event)
    }

    // --- F1: the keys, above the deck ---
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: rootClipboardPanel.deckTop - height - 130
        z: 2000
        width: 500
        height: sheet.implicitHeight + 32
        visible: opacity > 0.01
        opacity: rootClipboardPanel.shortcutsOpen ? 1 : 0
        radius: rootClipboardPanel.ct.cardRadius
        color: rootClipboardPanel.ct.sheetColor
        border.width: 1
        border.color: rootClipboardPanel.ct.borderColor

        Behavior on opacity {
            NumberAnimation {
                duration: 120
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: rootClipboardPanel.shortcutsOpen = false
        }

        Column {
            id: sheet

            anchors {
                fill: parent
                margins: 16
            }
            spacing: 8

            Repeater {
                model: rootClipboardPanel.shortcuts

                Row {
                    required property var modelData

                    spacing: 16

                    Rectangle {
                        width: 150
                        height: 24
                        radius: 12
                        color: rootClipboardPanel.ct.keyColor

                        Text {
                            anchors.centerIn: parent
                            text: parent.parent.modelData.keys
                            color: rootClipboardPanel.ct.accentColor
                            font.pixelSize: rootClipboardPanel.ct.bodyPixelSize
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: parent.modelData.action
                        color: rootClipboardPanel.ct.primaryTextColor
                        font.pixelSize: rootClipboardPanel.ct.bodyPixelSize + 1
                    }
                }
            }
        }
    }

    function handleKey(event) {
        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
        const alt = (event.modifiers & Qt.AltModifier) !== 0;
        const shift = (event.modifiers & Qt.ShiftModifier) !== 0;

        event.accepted = true;
        // The dialog takes every key while it asks.
        if (clearAsking) {
            if (event.key === Qt.Key_Escape)
                clearAsking = false;
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                confirmClear();
            else if (event.key === Qt.Key_Space || event.key === Qt.Key_P)
                clearPins = pinCount > 0 && !clearPins;
            return;
        }
        if (event.key === Qt.Key_D && ctrl && shift) {
            clearPins = false;
            shortcutsOpen = false;
            clearAsking = true;
        } else if (event.key === Qt.Key_Escape) {
            if (shortcutsOpen)
                shortcutsOpen = false;
            else if (service.searchText.length > 0)
                service.searchText = "";
            else
                closeRequested();
        } else if (event.key === Qt.Key_F1) {
            shortcutsOpen = !shortcutsOpen;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            restoreRequested(selected);
        } else if (event.key === Qt.Key_Delete && shift) {
            service.deleteEntry(selected);
        } else if (event.key === Qt.Key_S && (ctrl || alt)) {
            service.toggleStar(selected);
        } else if (ctrl && event.key >= Qt.Key_1 && event.key <= Qt.Key_5) {
            toggleFilter(filterKeys[event.key - Qt.Key_1]);
        } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Down || event.key === Qt.Key_Tab) {
            service.moveSelection(1);
        } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Up || event.key === Qt.Key_Backtab) {
            service.moveSelection(-1);
        } else if (event.key === Qt.Key_Home) {
            service.setSelection(0);
        } else if (event.key === Qt.Key_End) {
            service.setSelection(entries.length - 1);
        } else if (event.key === Qt.Key_Backspace) {
            service.searchText = ctrl ? "" : service.searchText.slice(0, -1);
        } else if (!ctrl && !alt && event.text.length === 1 && event.text >= " ") {
            service.searchText = service.searchText + event.text;
        } else {
            event.accepted = false;
        }
    }

    function confirmClear() {
        service.clearHistory(clearPins && pinCount > 0);
        clearAsking = false;
    }

    function toggleFilter(key) {
        if (key === "pins")
            service.starredOnly = !service.starredOnly;
        else
            service.toggleTypeFilter(key);
    }

    function statusText() {
        if (service.error.length > 0)
            return service.error;
        if (service.loading && service.entries.length === 0)
            return "reading the clipboard…";

        const filters = (service.starredOnly ? ["pins"] : []).concat(service.activeTypeFilters).map(key => filterNames[key] || key);
        const narrowed = service.searchText.length > 0 || filters.length > 0;
        const parts = [];

        if (entries.length === 0)
            parts.push(narrowed ? "nothing matches" : "the clipboard is empty");
        else if (narrowed)
            parts.push(entries.length + " of " + service.entries.length);
        if (filters.length > 0)
            parts.push(filters.join(", ") + " only");
        if (!narrowed)
            parts.push("type to search  ·  F1 keys");
        return parts.join("  ·  ");
    }
}
