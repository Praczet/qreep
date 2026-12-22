import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import "../../../../components" as Components

// The updates, as a card hanging from the bar: how many wait, the biggest changes
// first, and the chosen one opened up in place (what it is, who needs it, what triage
// said). One Update button at the bottom, with what it will ask of you afterwards.
// Keys: ↑↓ choose, typing filters (~ hides matches), Esc clears the filter, then closes.
PanelWindow {
    id: rootUpcheckerPanel

    required property QtObject theme
    required property QtObject service
    property var triageController: null
    property bool open: false

    signal closeRequested

    readonly property QtObject ut: theme.modules.bar.upchecker
    readonly property QtObject bar: theme.modules.bar
    property string filterText: ""
    property bool filterVisible: false
    property real presence: 0
    readonly property string normalizedFilterText: filterText.trim()
    readonly property bool excludeFilter: normalizedFilterText.charAt(0) === "~"
    readonly property string filterNeedle: excludeFilter ? normalizedFilterText.slice(1).trim().toLowerCase() : normalizedFilterText.toLowerCase()
    readonly property bool filterActive: filterNeedle.length > 0
    // "big", "new" or "rebuild" after a click on the summary; "" shows every size.
    property string sizeFilter: ""
    readonly property var filteredUpdates: versions.sorted(service.updates, service.restartRebootPackages, service.restartSessionPackages).filter(update => matchesFilter(update))
    readonly property var sizeCounts: versions.sizeCounts(service.updates)
    readonly property int count: service.updates.length

    readonly property UpcheckerVersions versions: UpcheckerVersions {}

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    // The card is opaque enough for the shared blur rule; the rest of the layer is clear.
    WlrLayershell.namespace: "qreep-blurred-upchecker"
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
    onFilteredUpdatesChanged: updatesList.currentIndex = currentFilteredIndex()

    Behavior on presence {
        NumberAnimation {
            duration: rootUpcheckerPanel.open ? rootUpcheckerPanel.ut.enterDuration : rootUpcheckerPanel.ut.exitDuration
        }
    }

    // Slots: the count, the restart note, up to seven rows, the bottom.
    readonly property Components.QreepEntrance entrance: Components.QreepEntrance {
        presence: rootUpcheckerPanel.presence
        leaving: !rootUpcheckerPanel.open
        slots: 10
    }

    // --- filter and selection -------------------------------------------------------------
    function matchesFilter(update) {
        if (sizeFilter.length > 0 && update.size !== sizeFilter)
            return false;
        if (!filterActive)
            return true;
        const containsNeedle = [update.name, update.oldVer, update.newVer].join(" ").toLowerCase().indexOf(filterNeedle) >= 0;

        return excludeFilter ? !containsNeedle : containsNeedle;
    }

    function currentFilteredIndex() {
        return filteredUpdates.findIndex(update => update.sourceIndex === service.selectedIndex);
    }

    function selectFilteredIndex(index) {
        if (filteredUpdates.length === 0)
            return;
        const bounded = Math.max(0, Math.min(index, filteredUpdates.length - 1));

        service.selectIndex(filteredUpdates[bounded].sourceIndex);
        updatesList.currentIndex = bounded;
        updatesList.positionViewAtIndex(bounded, ListView.Contain);
    }

    function selectFilteredOffset(offset) {
        const current = currentFilteredIndex();

        selectFilteredIndex(current < 0 ? (offset > 0 ? 0 : filteredUpdates.length - 1) : current + offset);
    }

    function showFilter(initialText) {
        filterVisible = true;
        filterInput.forceActiveFocus();
        if (initialText !== undefined && initialText.length > 0)
            filterText += initialText;
        filterInput.cursorPosition = filterInput.text.length;
    }

    function hideFilter() {
        filterVisible = false;
        keys.forceActiveFocus();
    }

    function handleEscape() {
        if (filterVisible) {
            hideFilter();
        } else if (filterText.length > 0) {
            filterText = "";
            keys.forceActiveFocus();
        } else if (sizeFilter.length > 0) {
            sizeFilter = "";
        } else {
            closeRequested();
        }
    }

    function handlePanelKey(event) {
        if (event.key === Qt.Key_Down || event.key === Qt.Key_Up) {
            selectFilteredOffset(event.key === Qt.Key_Down ? 1 : -1);
            event.accepted = true;
            return;
        }
        if (event.modifiers !== Qt.NoModifier && event.modifiers !== Qt.ShiftModifier)
            return;
        if (event.text.length === 1 && event.text.charCodeAt(0) >= 32) {
            showFilter(event.text);
            event.accepted = true;
        }
    }

    // --- triage ---------------------------------------------------------------------------
    function triageDecision(packageName) {
        if (!triageController || !triageController.service || !triageController.service.decisionByPackage)
            return null;
        const item = triageController.service.decisionByPackage[String(packageName || "")];

        return item && item.latestDecision ? item.latestDecision : null;
    }

    function triageLabel(kind) {
        return ({
                "keep": "keep",
                "investigate": "investigate",
                "plan-remove": "plan remove",
                "skip": "skip"
            })[kind] || "";
    }

    function triageColor(kind) {
        switch (kind) {
        case "keep":
            return theme.modules.triage.successColor;
        case "investigate":
            return theme.modules.triage.warningColor;
        case "plan-remove":
            return theme.modules.triage.errorColor;
        default:
            return ut.dimColor;
        }
    }

    function triageText(decision) {
        if (!decision)
            return "No triage decision yet.";
        const when = decision.ts ? Qt.formatDateTime(new Date(Number(decision.ts) * 1000), "d MMM HH:mm") : "";

        return ["Triage said " + triageLabel(String(decision.kind || "")), when, decision.note ? String(decision.note) : ""].filter(part => part.length > 0).join("  ·  ");
    }

    function openTriageUpdates() {
        if (!triageController || !triageController.showUpdates)
            return;
        closeRequested();
        triageController.showUpdates();
    }

    function openTriagePackage(packageName) {
        if (!triageController || !triageController.showPackage)
            return;
        closeRequested();
        triageController.showPackage(packageName);
    }

    function listPreview(values) {
        if (!Array.isArray(values) || values.length === 0)
            return "";
        const limit = ut.dependencyPreviewLimit;

        return values.slice(0, limit).join(", ") + (values.length > limit ? " and " + (values.length - limit) + " more" : "");
    }

    function sizeColor(size) {
        return size === "big" ? ut.warningColor : size === "new" ? ut.accentColor : ut.faintColor;
    }

    // --- keys -----------------------------------------------------------------------------
    Item {
        id: keys

        focus: true
        Keys.onPressed: event => rootUpcheckerPanel.handlePanelKey(event)
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        enabled: rootUpcheckerPanel.open
        onActivated: rootUpcheckerPanel.handleEscape()
    }

    // A click beside the card closes it.
    MouseArea {
        anchors.fill: parent
        onClicked: rootUpcheckerPanel.closeRequested()
    }

    // --- the card ---------------------------------------------------------------------------
    Rectangle {
        id: card

        readonly property real fromBar: rootUpcheckerPanel.bar.height + rootUpcheckerPanel.bar.topPadding + rootUpcheckerPanel.ut.panelMargin

        anchors.right: parent.right
        anchors.rightMargin: rootUpcheckerPanel.ut.panelMargin
        anchors.top: rootUpcheckerPanel.bar.atBottom ? undefined : parent.top
        anchors.topMargin: fromBar
        anchors.bottom: rootUpcheckerPanel.bar.atBottom ? parent.bottom : undefined
        anchors.bottomMargin: fromBar
        width: rootUpcheckerPanel.ut.panelWidth
        height: body.implicitHeight + rootUpcheckerPanel.ut.panelPadding * 2
        radius: rootUpcheckerPanel.ut.panelRadius
        color: rootUpcheckerPanel.ut.panelColor
        border.width: 1
        border.color: rootUpcheckerPanel.ut.borderColor
        opacity: rootUpcheckerPanel.entrance.backdrop()
        // Drops out of the bar, and goes back into it.
        transform: Translate {
            y: (1 - rootUpcheckerPanel.entrance.backdrop()) * rootUpcheckerPanel.ut.panelTravel * (rootUpcheckerPanel.bar.atBottom ? 1 : -1)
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

        Column {
            id: body

            anchors.fill: parent
            anchors.margins: rootUpcheckerPanel.ut.panelPadding
            spacing: 14

            // The count, and two quiet buttons.
            Item {
                width: parent.width
                height: countColumn.implicitHeight
                opacity: rootUpcheckerPanel.entrance.shown(0)

                Column {
                    id: countColumn

                    spacing: 2

                    Row {
                        spacing: 12

                        Text {
                            id: countText

                            text: rootUpcheckerPanel.service.loadingUpdates && rootUpcheckerPanel.count === 0 ? "…" : String(rootUpcheckerPanel.filterActive || rootUpcheckerPanel.sizeFilter.length > 0 ? rootUpcheckerPanel.filteredUpdates.length : rootUpcheckerPanel.entrance.count(rootUpcheckerPanel.count, 0))
                            color: rootUpcheckerPanel.service.error.length > 0 ? rootUpcheckerPanel.ut.errorColor : rootUpcheckerPanel.count > 0 ? rootUpcheckerPanel.ut.accentColor : rootUpcheckerPanel.ut.goodColor
                            font.pixelSize: rootUpcheckerPanel.ut.numberPixelSize
                            font.weight: Font.Light
                        }

                        Text {
                            anchors.baseline: countText.baseline
                            text: rootUpcheckerPanel.headline()
                            color: rootUpcheckerPanel.ut.dimColor
                            font.pixelSize: rootUpcheckerPanel.ut.bodyPixelSize + 1
                        }
                    }

                    Text {
                        visible: text.length > 0
                        width: rootUpcheckerPanel.ut.panelWidth - rootUpcheckerPanel.ut.panelPadding * 2 - 170
                        elide: Text.ElideRight
                        text: rootUpcheckerPanel.versions.afterwards(rootUpcheckerPanel.service.updates, rootUpcheckerPanel.service.restartRebootPackages, rootUpcheckerPanel.service.restartSessionPackages)
                        color: rootUpcheckerPanel.ut.dimColor
                        font.pixelSize: rootUpcheckerPanel.ut.smallPixelSize
                    }
                }

                Row {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.topMargin: 6
                    spacing: 6

                    UpcheckerQuietButton {
                        ut: rootUpcheckerPanel.ut
                        label: rootUpcheckerPanel.service.loadingUpdates ? "checking…" : "Refresh"
                        enabled: !rootUpcheckerPanel.service.loadingUpdates
                        onClicked: rootUpcheckerPanel.service.refreshWithPulse()
                    }

                    UpcheckerQuietButton {
                        ut: rootUpcheckerPanel.ut
                        label: "Triage"
                        enabled: rootUpcheckerPanel.triageController !== null
                        onClicked: rootUpcheckerPanel.openTriageUpdates()
                    }
                }
            }

            // What the updates are made of. A click shows only that size; again shows all.
            Row {
                visible: rootUpcheckerPanel.count > 0
                spacing: 6
                opacity: rootUpcheckerPanel.entrance.shown(0)

                Repeater {
                    model: [
                        { "size": "big", "label": "big" },
                        { "size": "new", "label": "new" },
                        { "size": "rebuild", "label": "rebuilds" }
                    ].filter(part => rootUpcheckerPanel.sizeCounts[part.size] > 0)

                    Rectangle {
                        id: chip

                        required property var modelData

                        readonly property bool on: rootUpcheckerPanel.sizeFilter === modelData.size
                        readonly property color tone: rootUpcheckerPanel.sizeColor(modelData.size)

                        width: chipRow.implicitWidth + 24
                        height: 28
                        radius: 14
                        color: on ? Qt.alpha(tone, 0.2) : chipMouse.containsMouse ? rootUpcheckerPanel.ut.fieldColor : "transparent"
                        border.width: 1
                        border.color: on ? tone : rootUpcheckerPanel.ut.borderColor

                        Row {
                            id: chipRow

                            anchors.centerIn: parent
                            spacing: 7

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 8
                                height: 8
                                radius: 4
                                color: chip.modelData.size === "rebuild" ? "transparent" : chip.tone
                                border.width: 1.5
                                border.color: chip.modelData.size === "rebuild" ? rootUpcheckerPanel.ut.dimColor : chip.tone
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: rootUpcheckerPanel.sizeCounts[chip.modelData.size] + " " + chip.modelData.label
                                color: chip.on ? rootUpcheckerPanel.ut.textColor : rootUpcheckerPanel.ut.dimColor
                                font.pixelSize: rootUpcheckerPanel.ut.smallPixelSize
                            }
                        }

                        MouseArea {
                            id: chipMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: rootUpcheckerPanel.sizeFilter = chip.on ? "" : chip.modelData.size
                        }
                    }
                }
            }

            // A restart owed by updates already installed.
            Rectangle {
                visible: rootUpcheckerPanel.service.restartNeeded
                width: parent.width
                height: restartColumn.implicitHeight + 22
                radius: rootUpcheckerPanel.ut.rowRadius
                color: Qt.alpha(rootUpcheckerPanel.ut.warningColor, 0.12)
                border.width: 1
                border.color: Qt.alpha(rootUpcheckerPanel.ut.warningColor, 0.5)
                opacity: rootUpcheckerPanel.entrance.shown(1)

                Column {
                    id: restartColumn

                    anchors.verticalCenter: parent.verticalCenter
                    x: 16
                    width: parent.width - 32
                    spacing: 3

                    Text {
                        text: rootUpcheckerPanel.service.restartSummary
                        color: rootUpcheckerPanel.ut.warningColor
                        font.pixelSize: rootUpcheckerPanel.ut.namePixelSize
                        font.weight: Font.DemiBold
                    }

                    Text {
                        width: parent.width
                        text: rootUpcheckerPanel.service.restartDetails
                        color: rootUpcheckerPanel.ut.textColor
                        font.pixelSize: rootUpcheckerPanel.ut.smallPixelSize
                        elide: Text.ElideRight
                    }
                }
            }

            // Nothing to list: say why.
            Text {
                visible: text.length > 0
                width: parent.width
                topPadding: 10
                bottomPadding: 10
                horizontalAlignment: Text.AlignHCenter
                text: rootUpcheckerPanel.emptyText()
                color: rootUpcheckerPanel.service.error.length > 0 ? rootUpcheckerPanel.ut.errorColor : rootUpcheckerPanel.ut.dimColor
                font.pixelSize: rootUpcheckerPanel.ut.bodyPixelSize
                wrapMode: Text.Wrap
            }

            ListView {
                id: updatesList

                visible: rootUpcheckerPanel.filteredUpdates.length > 0
                width: parent.width
                height: Math.min(contentHeight, rootUpcheckerPanel.ut.maxListHeight, rootUpcheckerPanel.height - card.fromBar * 2 - 220)
                clip: true
                spacing: 2
                model: rootUpcheckerPanel.filteredUpdates
                currentIndex: -1
                highlightFollowsCurrentItem: false
                boundsBehavior: Flickable.StopAtBounds

                // One shape that glides to the chosen row and grows with it.
                highlight: Rectangle {
                    width: updatesList.width
                    y: updatesList.currentItem ? updatesList.currentItem.y : 0
                    height: updatesList.currentItem ? updatesList.currentItem.height : 0
                    radius: rootUpcheckerPanel.ut.rowRadius
                    color: rootUpcheckerPanel.ut.glideColor
                    // ListView puts its current row back to 0 whenever the list changes;
                    // only a row that is really chosen gets the highlight.
                    visible: updatesList.currentItem !== null && updatesList.currentItem.chosen === true

                    Behavior on y {
                        SpringAnimation {
                            spring: rootUpcheckerPanel.ut.glideSpring
                            damping: rootUpcheckerPanel.ut.glideDamping
                        }
                    }
                }

                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                }

                delegate: Item {
                    id: row

                    required property var modelData
                    required property int index

                    readonly property bool chosen: modelData.sourceIndex === rootUpcheckerPanel.service.selectedIndex
                    readonly property var decision: rootUpcheckerPanel.triageDecision(modelData.name)
                    readonly property string decisionKind: decision ? String(decision.kind || "") : ""
                    readonly property int same: rootUpcheckerPanel.versions.commonPrefix(modelData.oldVer, modelData.newVer)
                    readonly property color tone: rootUpcheckerPanel.sizeColor(modelData.size)

                    width: updatesList.width
                    height: rootUpcheckerPanel.ut.rowHeight + (chosen ? details.implicitHeight + 10 : 0)
                    clip: true
                    opacity: rootUpcheckerPanel.entrance.shown(2 + Math.min(index, 6))
                    transform: Translate {
                        y: rootUpcheckerPanel.entrance.rise(2 + Math.min(row.index, 6)) / 3
                    }

                    Behavior on height {
                        NumberAnimation {
                            duration: 260
                            easing.type: Easing.OutCubic
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: rootUpcheckerPanel.selectFilteredIndex(row.index)
                    }

                    // The line itself.
                    Item {
                        width: parent.width
                        height: rootUpcheckerPanel.ut.rowHeight

                        Rectangle {
                            id: dot

                            anchors.verticalCenter: parent.verticalCenter
                            x: rootUpcheckerPanel.ut.rowPadding
                            width: 9
                            height: 9
                            radius: 4.5
                            color: row.modelData.size === "rebuild" ? "transparent" : row.tone
                            border.width: 1.5
                            border.color: row.tone
                        }

                        Text {
                            id: nameText

                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: dot.right
                            anchors.leftMargin: 12
                            width: Math.min(implicitWidth, parent.width - versionRow.width - 190)
                            text: row.modelData.name
                            textFormat: Text.PlainText
                            color: rootUpcheckerPanel.ut.textColor
                            font.pixelSize: rootUpcheckerPanel.ut.namePixelSize
                            font.weight: row.chosen ? Font.DemiBold : Font.Normal
                            elide: Text.ElideRight
                        }

                        // Installing this one asks for a reboot or a new session.
                        Rectangle {
                            id: restartBadge

                            visible: row.modelData.restart.length > 0
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: nameText.right
                            anchors.leftMargin: 10
                            width: visible ? restartText.implicitWidth + 16 : 0
                            height: 20
                            radius: 10
                            color: Qt.alpha(rootUpcheckerPanel.ut.warningColor, 0.14)

                            Text {
                                id: restartText

                                anchors.centerIn: parent
                                text: row.modelData.restart === "reboot" ? "↻ reboot" : "↻ log out"
                                color: rootUpcheckerPanel.ut.warningColor
                                font.pixelSize: rootUpcheckerPanel.ut.smallPixelSize - 1
                            }
                        }

                        Rectangle {
                            visible: row.decisionKind.length > 0 && rootUpcheckerPanel.triageLabel(row.decisionKind).length > 0
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: restartBadge.visible ? restartBadge.right : nameText.right
                            anchors.leftMargin: restartBadge.visible ? 6 : 10
                            width: badgeText.implicitWidth + 16
                            height: 20
                            radius: 10
                            color: Qt.alpha(rootUpcheckerPanel.triageColor(row.decisionKind), 0.14)

                            Text {
                                id: badgeText

                                anchors.centerIn: parent
                                text: rootUpcheckerPanel.triageLabel(row.decisionKind)
                                color: rootUpcheckerPanel.triageColor(row.decisionKind)
                                font.pixelSize: rootUpcheckerPanel.ut.smallPixelSize - 1
                            }
                        }

                        // old → new, with the part that moved in the change's colour.
                        Row {
                            id: versionRow

                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            anchors.rightMargin: rootUpcheckerPanel.ut.rowPadding

                            Text {
                                text: row.modelData.oldVer + "  →  "
                                textFormat: Text.PlainText
                                color: rootUpcheckerPanel.ut.faintColor
                                font.pixelSize: rootUpcheckerPanel.ut.smallPixelSize
                                font.family: "monospace"
                            }

                            Text {
                                text: row.modelData.newVer.slice(0, row.same)
                                textFormat: Text.PlainText
                                color: rootUpcheckerPanel.ut.dimColor
                                font.pixelSize: rootUpcheckerPanel.ut.smallPixelSize
                                font.family: "monospace"
                            }

                            Text {
                                text: row.modelData.newVer.slice(row.same)
                                textFormat: Text.PlainText
                                color: row.modelData.size === "rebuild" ? rootUpcheckerPanel.ut.dimColor : row.tone
                                font.pixelSize: rootUpcheckerPanel.ut.smallPixelSize
                                font.family: "monospace"
                                font.weight: Font.DemiBold
                            }
                        }
                    }

                    // The chosen one, opened up.
                    Column {
                        id: details

                        visible: row.chosen
                        x: rootUpcheckerPanel.ut.rowPadding + 21
                        y: rootUpcheckerPanel.ut.rowHeight - 4
                        width: parent.width - x - rootUpcheckerPanel.ut.rowPadding
                        spacing: 6

                        readonly property var info: rootUpcheckerPanel.service.details

                        Text {
                            visible: rootUpcheckerPanel.service.detailsView !== "details"
                            width: parent.width
                            text: rootUpcheckerPanel.service.detailsView === "error" ? rootUpcheckerPanel.service.error : "Reading the package…"
                            color: rootUpcheckerPanel.service.detailsView === "error" ? rootUpcheckerPanel.ut.errorColor : rootUpcheckerPanel.ut.dimColor
                            font.pixelSize: rootUpcheckerPanel.ut.bodyPixelSize
                            wrapMode: Text.Wrap
                        }

                        Text {
                            visible: rootUpcheckerPanel.service.detailsView === "details" && text.length > 0
                            width: parent.width
                            text: details.info.desc || ""
                            textFormat: Text.PlainText
                            color: rootUpcheckerPanel.ut.textColor
                            font.pixelSize: rootUpcheckerPanel.ut.bodyPixelSize
                            wrapMode: Text.Wrap
                        }

                        Repeater {
                            model: rootUpcheckerPanel.service.detailsView === "details" ? [
                                {
                                    "label": "needed by",
                                    "value": rootUpcheckerPanel.listPreview(details.info.requiredby)
                                },
                                {
                                    "label": "depends on",
                                    "value": rootUpcheckerPanel.listPreview(details.info.depends)
                                },
                                {
                                    "label": "from",
                                    "value": [details.info.repo, details.info.arch].filter(part => part).join(", ")
                                }
                            ].filter(fact => fact.value.length > 0) : []

                            Row {
                                required property var modelData

                                width: details.width
                                spacing: 10

                                Text {
                                    width: 74
                                    text: parent.modelData.label
                                    color: rootUpcheckerPanel.ut.dimColor
                                    font.pixelSize: rootUpcheckerPanel.ut.smallPixelSize
                                }

                                Text {
                                    width: parent.width - 84
                                    text: parent.modelData.value
                                    textFormat: Text.PlainText
                                    color: rootUpcheckerPanel.ut.textColor
                                    font.pixelSize: rootUpcheckerPanel.ut.smallPixelSize
                                    wrapMode: Text.Wrap
                                }
                            }
                        }

                        Text {
                            visible: rootUpcheckerPanel.service.detailsView === "details" && String(details.info.url || "").length > 0
                            text: String(details.info.url || "")
                            textFormat: Text.PlainText
                            color: rootUpcheckerPanel.ut.accentColor
                            font.pixelSize: rootUpcheckerPanel.ut.smallPixelSize
                            font.underline: urlMouse.containsMouse

                            MouseArea {
                                id: urlMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Qt.openUrlExternally(details.info.url)
                            }
                        }

                        Item {
                            width: parent.width
                            height: 30

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - triageButton.width - 12
                                text: rootUpcheckerPanel.triageText(row.decision)
                                textFormat: Text.PlainText
                                color: row.decision ? rootUpcheckerPanel.triageColor(row.decisionKind) : rootUpcheckerPanel.ut.dimColor
                                font.pixelSize: rootUpcheckerPanel.ut.smallPixelSize
                                elide: Text.ElideRight
                            }

                            UpcheckerQuietButton {
                        ut: rootUpcheckerPanel.ut
                                id: triageButton

                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                label: "Show in Triage"
                                enabled: rootUpcheckerPanel.triageController !== null
                                onClicked: rootUpcheckerPanel.openTriagePackage(row.modelData.name)
                            }
                        }
                    }
                }
            }

            // The filter: opens when you type.
            Rectangle {
                width: parent.width
                height: rootUpcheckerPanel.filterVisible || rootUpcheckerPanel.filterActive ? 40 : 0
                visible: height > 1
                radius: 20
                color: rootUpcheckerPanel.ut.fieldColor
                border.width: 1
                border.color: rootUpcheckerPanel.filterActive ? Qt.alpha(rootUpcheckerPanel.ut.accentColor, 0.6) : rootUpcheckerPanel.ut.borderColor
                clip: true

                Behavior on height {
                    NumberAnimation {
                        duration: 200
                        easing.type: Easing.OutCubic
                    }
                }

                Text {
                    id: filterMode

                    anchors.verticalCenter: parent.verticalCenter
                    x: 16
                    text: rootUpcheckerPanel.excludeFilter ? "hide" : "show"
                    color: rootUpcheckerPanel.excludeFilter ? rootUpcheckerPanel.ut.warningColor : rootUpcheckerPanel.ut.accentColor
                    font.pixelSize: rootUpcheckerPanel.ut.smallPixelSize
                    font.weight: Font.DemiBold
                }

                Text {
                    visible: filterInput.text.length === 0
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: filterMode.right
                    anchors.leftMargin: 10
                    text: "type to filter; start with ~ to hide what matches"
                    color: rootUpcheckerPanel.ut.faintColor
                    font.pixelSize: rootUpcheckerPanel.ut.smallPixelSize
                }

                TextInput {
                    id: filterInput

                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: filterMode.right
                    anchors.leftMargin: 10
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    text: rootUpcheckerPanel.filterText
                    color: rootUpcheckerPanel.ut.textColor
                    selectionColor: Qt.alpha(rootUpcheckerPanel.ut.accentColor, 0.4)
                    font.pixelSize: rootUpcheckerPanel.ut.bodyPixelSize + 1
                    clip: true

                    onTextChanged: {
                        if (rootUpcheckerPanel.filterText !== text)
                            rootUpcheckerPanel.filterText = text;
                    }

                    Keys.onReturnPressed: rootUpcheckerPanel.hideFilter()
                    Keys.onEnterPressed: rootUpcheckerPanel.hideFilter()
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Down || event.key === Qt.Key_Up)
                            rootUpcheckerPanel.handlePanelKey(event);
                    }
                }
            }

            // The bottom: the keys, and the one button that matters.
            Item {
                width: parent.width
                height: 42
                opacity: rootUpcheckerPanel.entrance.shown(9)

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "↑↓ choose   type to filter   Esc close"
                    color: rootUpcheckerPanel.ut.faintColor
                    font.pixelSize: rootUpcheckerPanel.ut.smallPixelSize
                }

                Rectangle {
                    id: updateButton

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: updateLabel.implicitWidth + 44
                    height: 40
                    radius: 20
                    color: updateMouse.containsMouse ? Qt.lighter(rootUpcheckerPanel.ut.accentColor, 1.1) : rootUpcheckerPanel.ut.accentColor
                    opacity: rootUpcheckerPanel.count > 0 ? 1 : 0.45
                    scale: updateMouse.pressed ? 0.96 : 1

                    Behavior on scale {
                        NumberAnimation {
                            duration: 120
                        }
                    }

                    Text {
                        id: updateLabel

                        anchors.centerIn: parent
                        text: rootUpcheckerPanel.count > 0 ? "Update " + (rootUpcheckerPanel.count === 1 ? "it" : "all " + rootUpcheckerPanel.count) : "Update"
                        color: rootUpcheckerPanel.ut.onAccentColor
                        font.pixelSize: rootUpcheckerPanel.ut.namePixelSize - 1
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: updateMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: rootUpcheckerPanel.service.update()
                    }
                }
            }
        }
    }

    function headline() {
        if (service.loadingUpdates)
            return "checking…";
        if (service.error.length > 0)
            return "could not check";
        if (filterActive || sizeFilter.length > 0)
            return "of " + count + " shown";
        return count === 1 ? "update waiting" : count > 0 ? "updates waiting" : "all up to date";
    }

    function emptyText() {
        if (filteredUpdates.length > 0)
            return "";
        if (service.loadingUpdates)
            return "Asking checkupdates…";
        if (service.error.length > 0)
            return service.error;
        if (count > 0)
            return "Nothing matches. Esc clears the filter.";
        return "Nothing to install. The pill pulses when that changes.";
    }
}
