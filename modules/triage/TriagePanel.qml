import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../components" as Components

// Triage, as a page in the journal's family: five counts you can click, the packages in
// that category, and the chosen one with its neighbours and the decision about it.
// Looking closer (Enter) runs `triagectl why`, which writes to the Triage history, so
// it stays something you ask for, not something the arrow keys do.
PanelWindow {
    id: rootTriagePanel

    required property QtObject theme
    required property QtObject service
    required property bool panelOpen
    property bool canUpdate: false

    property bool decisionHistoryOpen: false
    property bool commandEventsOpen: false
    property real presence: 0

    signal closeRequested
    signal updateRequested

    readonly property QtObject tt: theme.modules.triage
    readonly property var details: selectedPackageDetails()
    readonly property var categories: [
        { "key": "updates", "label": "updates" },
        { "key": "orphans", "label": "orphans" },
        { "key": "dependencies", "label": "dependencies" },
        { "key": "explicit", "label": "explicit" },
        { "key": "total", "label": "installed" }
    ]

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    // The page blurs the wallpaper itself; the layer must not be blurred again.
    WlrLayershell.namespace: "qreep-triage"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: panelOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: panelOpen ? null : passThrough

    // While it leaves, clicks and the keyboard go to whatever is underneath.
    Region {
        id: passThrough
    }

    // The first frame is empty on purpose, or there is nothing to fade from.
    Component.onCompleted: {
        searchInput.forceActiveFocus();
        Qt.callLater(() => presence = panelOpen ? 1 : 0);
    }

    onPanelOpenChanged: {
        presence = panelOpen ? 1 : 0;
        if (panelOpen)
            searchInput.forceActiveFocus();
        else
            commandEventsOpen = false;
    }

    Behavior on presence {
        NumberAnimation {
            duration: rootTriagePanel.panelOpen ? rootTriagePanel.tt.enterDuration : rootTriagePanel.tt.exitDuration
        }
    }

    // Slots: the five counts, the list, the package, the footer.
    readonly property Components.QreepEntrance entrance: Components.QreepEntrance {
        presence: rootTriagePanel.presence
        leaving: !rootTriagePanel.panelOpen
        slots: 8
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        onActivated: {
            if (rootTriagePanel.commandEventsOpen)
                rootTriagePanel.commandEventsOpen = false;
            else if (neighbourhood.expanded.length > 0)
                neighbourhood.expanded = "";
            else
                rootTriagePanel.closeRequested();
        }
    }

    Shortcut {
        sequence: "Return"
        context: Qt.WindowShortcut
        onActivated: rootTriagePanel.service.inspectSelected()
    }

    Shortcut {
        sequence: "Ctrl+R"
        context: Qt.WindowShortcut
        onActivated: rootTriagePanel.service.refresh()
    }

    Connections {
        target: rootTriagePanel.service

        function onSelectedItemChanged() {
            rootTriagePanel.decisionHistoryOpen = false;
        }
    }

    // --- backdrop: the wallpaper, blurred, under a scrim ------------------------------
    FileView {
        id: wallpaperFile

        path: rootTriagePanel.theme.modules.wallpaper.currentWallpaperFile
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
        opacity: rootTriagePanel.entrance.backdrop()
        blurEnabled: true
        blur: 1
        blurMax: 48
        autoPaddingEnabled: false
    }

    Rectangle {
        anchors.fill: parent
        color: rootTriagePanel.tt.scrimColor
        opacity: rootTriagePanel.entrance.backdrop()
    }

    MouseArea {
        anchors.fill: parent
        onClicked: rootTriagePanel.closeRequested()
    }

    // --- the page ---------------------------------------------------------------------
    Column {
        id: page

        anchors.centerIn: parent
        spacing: 36
        scale: Math.min(1, (rootTriagePanel.width - rootTriagePanel.tt.pageMargin * 2) / implicitWidth, (rootTriagePanel.height - rootTriagePanel.tt.pageMargin * 2) / implicitHeight)

        // Five counts. Each one is a category: click it to list those packages.
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: rootTriagePanel.tt.numberGap

                Repeater {
                    model: rootTriagePanel.categories

                    Column {
                        id: number

                        required property var modelData
                        required property int index

                        readonly property bool active: rootTriagePanel.service.activeCategory === modelData.key
                        readonly property string value: rootTriagePanel.service.summaryCount(modelData.key)
                        readonly property string problem: rootTriagePanel.service.summaryError(modelData.key)

                        opacity: rootTriagePanel.entrance.shown(index)
                        transform: Translate {
                            y: -rootTriagePanel.entrance.rise(number.index) / 2
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: /^\d+$/.test(number.value) ? String(rootTriagePanel.entrance.count(Number(number.value), number.index)) : number.value
                            color: number.value === "!" ? rootTriagePanel.tt.errorColor : number.active ? rootTriagePanel.tt.accentColor : numberMouse.containsMouse ? rootTriagePanel.tt.textColor : rootTriagePanel.tt.dimColor
                            font.pixelSize: rootTriagePanel.tt.numberPixelSize
                            font.weight: Font.Light

                            // The whole count: the number and, by the margin, its name under it.
                            MouseArea {
                                id: numberMouse

                                anchors.fill: parent
                                anchors.margins: -12
                                anchors.bottomMargin: -36
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: rootTriagePanel.service.setCategory(number.modelData.key)
                            }

                            Behavior on color {
                                ColorAnimation {
                                    duration: 200
                                }
                            }
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: number.modelData.label
                            color: number.problem.length > 0 ? rootTriagePanel.tt.warningColor : rootTriagePanel.tt.dimColor
                            font.pixelSize: rootTriagePanel.tt.captionPixelSize
                        }

                        // The chosen one wears a small mark under its name.
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: number.active ? 22 : 0
                            height: 3
                            radius: 1.5
                            color: rootTriagePanel.tt.accentColor

                            Behavior on width {
                                NumberAnimation {
                                    duration: 240
                                    easing.type: Easing.OutCubic
                                }
                            }
                        }

                    }
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                opacity: rootTriagePanel.entrance.shown(4)
                text: rootTriagePanel.service.error.length > 0 ? rootTriagePanel.service.error : rootTriagePanel.service.status
                color: rootTriagePanel.service.error.length > 0 ? rootTriagePanel.tt.errorColor : rootTriagePanel.tt.faintColor
                font.pixelSize: rootTriagePanel.tt.smallPixelSize
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: rootTriagePanel.tt.gap

            // --- the list -------------------------------------------------------------
            Rectangle {
                id: listCard

                width: rootTriagePanel.tt.listCardWidth
                height: rootTriagePanel.tt.cardHeight
                radius: rootTriagePanel.tt.radius
                color: rootTriagePanel.tt.cardColor
                border.width: 1
                border.color: rootTriagePanel.tt.borderColor
                opacity: rootTriagePanel.entrance.shown(5)
                scale: rootTriagePanel.entrance.scale(5)
                transform: Translate {
                    y: rootTriagePanel.entrance.rise(5)
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: mouse => mouse.accepted = true
                }

                Column {
                    id: listTop

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: rootTriagePanel.tt.padding
                    spacing: 14

                    Item {
                        width: parent.width
                        height: 18

                        Text {
                            text: rootTriagePanel.service.categoryLabel(rootTriagePanel.service.activeCategory).toUpperCase()
                            color: rootTriagePanel.tt.dimColor
                            font.pixelSize: rootTriagePanel.tt.headingPixelSize
                            font.weight: Font.DemiBold
                            font.letterSpacing: 1.5
                        }

                        Text {
                            anchors.right: parent.right
                            text: rootTriagePanel.service.filteredItems.length + " shown"
                            color: rootTriagePanel.tt.faintColor
                            font.pixelSize: rootTriagePanel.tt.smallPixelSize
                        }
                    }

                    // Decisions: show only the packages with this one.
                    Flow {
                        width: parent.width
                        spacing: 6

                        Repeater {
                            model: [
                                { "filter": "all", "label": "all" },
                                { "filter": "none", "label": "undecided" },
                                { "filter": "keep", "label": "keep" },
                                { "filter": "investigate", "label": "investigate" },
                                { "filter": "plan-remove", "label": "plan remove" },
                                { "filter": "skip", "label": "skip" }
                            ]

                            TriagePill {
                                required property var modelData

                                tt: rootTriagePanel.tt
                                label: modelData.label
                                count: String(rootTriagePanel.service.decisionCount(modelData.filter))
                                tone: modelData.filter === "all" || modelData.filter === "none" ? rootTriagePanel.tt.accentColor : rootTriagePanel.tt.decisionColor(modelData.filter)
                                active: rootTriagePanel.service.activeDecisionFilter === modelData.filter
                                onClicked: rootTriagePanel.service.setDecisionFilter(modelData.filter)
                            }
                        }
                    }

                    Rectangle {
                        width: parent.width
                        height: 40
                        radius: 20
                        color: rootTriagePanel.tt.fieldColor
                        border.width: 1
                        border.color: searchInput.activeFocus ? Qt.alpha(rootTriagePanel.tt.accentColor, 0.6) : rootTriagePanel.tt.borderColor

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            x: 18
                            visible: searchInput.text.length === 0
                            text: "type to filter by name, source or decision"
                            color: rootTriagePanel.tt.faintColor
                            font.pixelSize: rootTriagePanel.tt.smallPixelSize
                        }

                        TextInput {
                            id: searchInput

                            anchors.fill: parent
                            anchors.leftMargin: 18
                            anchors.rightMargin: 18
                            text: rootTriagePanel.service.searchText
                            color: rootTriagePanel.tt.textColor
                            selectionColor: Qt.alpha(rootTriagePanel.tt.accentColor, 0.4)
                            font.pixelSize: rootTriagePanel.tt.bodyPixelSize
                            verticalAlignment: TextInput.AlignVCenter
                            clip: true

                            onTextEdited: rootTriagePanel.service.searchText = text

                            Keys.onPressed: event => {
                                if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab) {
                                    packageList.forceActiveFocus();
                                    event.accepted = true;
                                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                    rootTriagePanel.service.inspectSelected();
                                    event.accepted = true;
                                }
                            }
                        }
                    }
                }

                Text {
                    anchors.centerIn: packageList
                    visible: rootTriagePanel.service.filteredItems.length === 0
                    width: packageList.width - 40
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: rootTriagePanel.service.loadingDecisions ? "Reading packages…" : "Nothing here with this filter."
                    color: rootTriagePanel.tt.faintColor
                    font.pixelSize: rootTriagePanel.tt.bodyPixelSize
                }

                ListView {
                    id: packageList

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: listTop.bottom
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: rootTriagePanel.tt.padding - 10
                    anchors.rightMargin: rootTriagePanel.tt.padding - 10
                    anchors.topMargin: 12
                    anchors.bottomMargin: rootTriagePanel.tt.padding - 10
                    model: rootTriagePanel.service.filteredItems
                    currentIndex: rootTriagePanel.service.selectedIndex
                    clip: true
                    spacing: 2
                    boundsBehavior: Flickable.StopAtBounds
                    highlightFollowsCurrentItem: false

                    onCurrentIndexChanged: rootTriagePanel.service.setSelection(currentIndex)

                    // One shape that glides to the chosen row.
                    highlight: Rectangle {
                        width: packageList.width
                        height: rootTriagePanel.tt.rowHeight
                        y: packageList.currentItem ? packageList.currentItem.y : 0
                        radius: rootTriagePanel.tt.rowRadius
                        color: rootTriagePanel.tt.glideColor
                        visible: packageList.currentIndex >= 0

                        Behavior on y {
                            SpringAnimation {
                                spring: rootTriagePanel.tt.glideSpring
                                damping: rootTriagePanel.tt.glideDamping
                            }
                        }
                    }

                    delegate: TriageCard {
                        required property var modelData
                        required property int index

                        tt: rootTriagePanel.tt
                        itemData: modelData
                        selected: rootTriagePanel.service.selectedIndex === index

                        onClicked: rootTriagePanel.service.setSelection(index)
                        onInspectRequested: {
                            rootTriagePanel.service.setSelection(index);
                            rootTriagePanel.service.inspectSelected();
                        }
                    }

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            rootTriagePanel.service.inspectSelected();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Up) {
                            if (rootTriagePanel.service.selectedIndex <= 0)
                                searchInput.forceActiveFocus();
                            else
                                rootTriagePanel.service.moveSelection(-1);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Down) {
                            rootTriagePanel.service.moveSelection(1);
                            event.accepted = true;
                        } else if (event.text && event.text.length === 1 && event.text >= " ") {
                            searchInput.forceActiveFocus();
                            searchInput.insert(searchInput.cursorPosition, event.text);
                            rootTriagePanel.service.searchText = searchInput.text;
                            event.accepted = true;
                        }
                    }
                }
            }

            // --- the package, or the command events ------------------------------------
            Rectangle {
                id: packageCard

                width: rootTriagePanel.tt.packageCardWidth
                height: rootTriagePanel.tt.cardHeight
                radius: rootTriagePanel.tt.radius
                color: rootTriagePanel.tt.cardColor
                border.width: 1
                border.color: rootTriagePanel.commandEventsOpen ? Qt.alpha(rootTriagePanel.tt.accentColor, 0.5) : rootTriagePanel.tt.borderColor
                opacity: rootTriagePanel.entrance.shown(6)
                scale: rootTriagePanel.entrance.scale(6)
                transform: Translate {
                    y: rootTriagePanel.entrance.rise(6)
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: mouse => mouse.accepted = true
                }

                // The package.
                Item {
                    visible: !rootTriagePanel.commandEventsOpen
                    anchors.fill: parent
                    anchors.margins: rootTriagePanel.tt.padding

                    Column {
                        id: packageTop

                        width: parent.width
                        spacing: 8

                        Text {
                            width: parent.width
                            text: rootTriagePanel.selectedPackageName()
                            textFormat: Text.PlainText
                            color: rootTriagePanel.service.selectedItem ? rootTriagePanel.tt.textColor : rootTriagePanel.tt.faintColor
                            font.pixelSize: rootTriagePanel.tt.namePixelSize
                            font.weight: Font.Light
                            elide: Text.ElideRight
                        }

                        Text {
                            visible: text.length > 0
                            text: rootTriagePanel.selectedMeta()
                            textFormat: Text.PlainText
                            color: rootTriagePanel.tt.dimColor
                            font.pixelSize: rootTriagePanel.tt.smallPixelSize
                        }

                        Text {
                            width: parent.width
                            visible: text.length > 0
                            text: rootTriagePanel.packageDescription()
                            textFormat: Text.PlainText
                            color: rootTriagePanel.tt.textColor
                            font.pixelSize: rootTriagePanel.tt.bodyPixelSize
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }

                        Text {
                            visible: rootTriagePanel.details !== null && String(rootTriagePanel.details.url || "").length > 0
                            text: rootTriagePanel.details ? String(rootTriagePanel.details.url || "") : ""
                            textFormat: Text.PlainText
                            color: rootTriagePanel.tt.accentColor
                            font.pixelSize: rootTriagePanel.tt.smallPixelSize
                            font.underline: urlMouse.containsMouse

                            MouseArea {
                                id: urlMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Qt.openUrlExternally(rootTriagePanel.details.url)
                            }
                        }
                    }

                    // Its neighbours, once you have looked; until then, the way to look.
                    Item {
                        id: middle

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: packageTop.bottom
                        anchors.bottom: decision.top
                        anchors.topMargin: 10
                        anchors.bottomMargin: 10

                        TriageNeighbourhood {
                            id: neighbourhood

                            visible: rootTriagePanel.details !== null
                            anchors.centerIn: parent
                            width: parent.width
                            height: expanded.length > 0 ? parent.height : Math.min(parent.height, rootTriagePanel.tt.neighbourhoodHeight)
                            tt: rootTriagePanel.tt
                            packageName: rootTriagePanel.details ? rootTriagePanel.details.package : ""
                            requiredBy: rootTriagePanel.details && Array.isArray(rootTriagePanel.details.requiredBy) ? rootTriagePanel.details.requiredBy : []
                            requires: rootTriagePanel.details && Array.isArray(rootTriagePanel.details.requires) ? rootTriagePanel.details.requires : []
                            explicitlyInstalled: rootTriagePanel.details !== null && String(rootTriagePanel.details.installReason || "").toLowerCase().indexOf("explicit") !== -1
                            onPicked: name => rootTriagePanel.service.focusPackage(name)

                            // Each new package draws its neighbours again.
                            onPackageNameChanged: revealAnimation.restart()

                            NumberAnimation on reveal {
                                id: revealAnimation

                                from: 0
                                to: 1
                                duration: 700
                                easing.type: Easing.OutCubic
                            }
                        }

                        Column {
                            visible: rootTriagePanel.details === null && rootTriagePanel.service.selectedItem !== null
                            anchors.centerIn: parent
                            spacing: 12

                            TriagePill {
                                anchors.horizontalCenter: parent.horizontalCenter
                                tt: rootTriagePanel.tt
                                label: rootTriagePanel.service.loadingDetails ? "Looking…" : "Look closer  ↵"
                                tone: rootTriagePanel.tt.accentColor
                                active: true
                                enabled: !rootTriagePanel.service.loadingDetails
                                implicitHeight: 40
                                onClicked: rootTriagePanel.service.inspectSelected()
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 420
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.Wrap
                                text: "Reads pacman -Qi and pactree for this package. Each look is written to the Triage history, so the arrow keys do not do it for you."
                                color: rootTriagePanel.tt.faintColor
                                font.pixelSize: rootTriagePanel.tt.smallPixelSize
                            }
                        }
                    }

                    // The decision about it.
                    Column {
                        id: decision

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        spacing: 12
                        enabled: rootTriagePanel.service.selectedItem !== null
                        opacity: enabled ? 1 : 0.4

                        Rectangle {
                            width: parent.width
                            height: 1
                            color: rootTriagePanel.tt.borderColor
                        }

                        Item {
                            width: parent.width
                            height: 30

                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 12

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "DECISION"
                                    color: rootTriagePanel.tt.dimColor
                                    font.pixelSize: rootTriagePanel.tt.headingPixelSize
                                    font.weight: Font.DemiBold
                                    font.letterSpacing: 1.5
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: rootTriagePanel.currentDecisionLine()
                                    textFormat: Text.PlainText
                                    color: rootTriagePanel.tt.decisionColor(rootTriagePanel.currentDecisionText())
                                    font.pixelSize: rootTriagePanel.tt.smallPixelSize
                                }
                            }

                            TriagePill {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                tt: rootTriagePanel.tt
                                label: "History"
                                count: String(rootTriagePanel.selectedDecisionHistory().length)
                                tone: rootTriagePanel.tt.accentColor
                                active: rootTriagePanel.decisionHistoryOpen
                                onClicked: rootTriagePanel.decisionHistoryOpen = !rootTriagePanel.decisionHistoryOpen
                            }
                        }

                        // The note for the next decision, or the past ones.
                        Rectangle {
                            width: parent.width
                            height: 64
                            radius: 16
                            color: rootTriagePanel.tt.fieldColor
                            border.width: 1
                            border.color: noteInput.activeFocus ? Qt.alpha(rootTriagePanel.tt.accentColor, 0.6) : rootTriagePanel.tt.borderColor
                            clip: true

                            Text {
                                visible: !rootTriagePanel.decisionHistoryOpen && noteInput.text.length === 0
                                x: 16
                                y: 12
                                text: "a note for the decision (optional)"
                                color: rootTriagePanel.tt.faintColor
                                font.pixelSize: rootTriagePanel.tt.smallPixelSize
                            }

                            TextInput {
                                id: noteInput

                                visible: !rootTriagePanel.decisionHistoryOpen
                                anchors.fill: parent
                                anchors.margins: 12
                                anchors.leftMargin: 16
                                text: rootTriagePanel.service.noteText
                                color: rootTriagePanel.tt.textColor
                                selectionColor: Qt.alpha(rootTriagePanel.tt.accentColor, 0.4)
                                font.pixelSize: rootTriagePanel.tt.bodyPixelSize
                                wrapMode: TextInput.Wrap
                                clip: true

                                onTextEdited: rootTriagePanel.service.noteText = text
                            }

                            ListView {
                                visible: rootTriagePanel.decisionHistoryOpen
                                anchors.fill: parent
                                anchors.margins: 10
                                anchors.leftMargin: 16
                                model: rootTriagePanel.selectedDecisionHistory()
                                clip: true
                                spacing: 3
                                boundsBehavior: Flickable.StopAtBounds

                                delegate: Text {
                                    required property var modelData

                                    width: ListView.view.width
                                    text: rootTriagePanel.decisionHistoryLine(modelData)
                                    textFormat: Text.PlainText
                                    color: rootTriagePanel.tt.decisionColor(String(modelData.kind || ""))
                                    font.pixelSize: rootTriagePanel.tt.smallPixelSize
                                    elide: Text.ElideRight
                                }
                            }

                            Text {
                                visible: rootTriagePanel.decisionHistoryOpen && rootTriagePanel.selectedDecisionHistory().length === 0
                                x: 16
                                y: 12
                                text: "No decisions about this package yet."
                                color: rootTriagePanel.tt.faintColor
                                font.pixelSize: rootTriagePanel.tt.smallPixelSize
                            }
                        }

                        Row {
                            spacing: 8

                            Repeater {
                                model: [
                                    { "kind": "keep", "label": "Keep" },
                                    { "kind": "investigate", "label": "Investigate" },
                                    { "kind": "plan-remove", "label": "Plan remove" },
                                    { "kind": "skip", "label": "Skip" }
                                ]

                                TriagePill {
                                    required property var modelData

                                    tt: rootTriagePanel.tt
                                    label: modelData.label
                                    tone: modelData.kind === "skip" ? rootTriagePanel.tt.textColor : rootTriagePanel.tt.decisionColor(modelData.kind)
                                    active: rootTriagePanel.currentDecisionText() === modelData.kind
                                    enabled: !rootTriagePanel.service.writingDecision
                                    implicitHeight: 36
                                    onClicked: rootTriagePanel.service.decideSelected(modelData.kind)
                                }
                            }
                        }
                    }
                }

                // The command events, in place of the package.
                Item {
                    visible: rootTriagePanel.commandEventsOpen
                    anchors.fill: parent
                    anchors.margins: rootTriagePanel.tt.padding

                    Item {
                        id: eventsTop

                        width: parent.width
                        height: 32

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 12

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "COMMAND EVENTS"
                                color: rootTriagePanel.tt.dimColor
                                font.pixelSize: rootTriagePanel.tt.headingPixelSize
                                font.weight: Font.DemiBold
                                font.letterSpacing: 1.5
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: rootTriagePanel.service.loadingEvents ? "reading…" : rootTriagePanel.service.commandEvents.length + " recent  ·  click one to copy its command"
                                color: rootTriagePanel.tt.faintColor
                                font.pixelSize: rootTriagePanel.tt.smallPixelSize
                            }
                        }

                        Row {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 6

                            TriagePill {
                                tt: rootTriagePanel.tt
                                label: "Refresh"
                                tone: rootTriagePanel.tt.accentColor
                                onClicked: rootTriagePanel.service.loadEvents()
                            }

                            TriagePill {
                                tt: rootTriagePanel.tt
                                label: "Back"
                                tone: rootTriagePanel.tt.accentColor
                                onClicked: rootTriagePanel.commandEventsOpen = false
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: !rootTriagePanel.service.loadingEvents && rootTriagePanel.service.commandEvents.length === 0
                        text: "No command events recorded yet."
                        color: rootTriagePanel.tt.faintColor
                        font.pixelSize: rootTriagePanel.tt.bodyPixelSize
                    }

                    ListView {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: eventsTop.bottom
                        anchors.bottom: parent.bottom
                        anchors.topMargin: 16
                        model: rootTriagePanel.service.commandEvents
                        clip: true
                        spacing: 4
                        boundsBehavior: Flickable.StopAtBounds

                        delegate: Rectangle {
                            id: eventRow

                            required property var modelData

                            width: ListView.view.width
                            height: 56
                            radius: 14
                            color: eventMouse.containsMouse ? rootTriagePanel.tt.fieldColor : "transparent"

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                x: 12
                                width: 8
                                height: 8
                                radius: 4
                                color: eventRow.modelData.ok ? rootTriagePanel.tt.successColor : rootTriagePanel.tt.errorColor
                            }

                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                x: 32
                                width: parent.width - 44
                                spacing: 3

                                Text {
                                    width: parent.width
                                    text: rootTriagePanel.service.eventCommandLine(eventRow.modelData)
                                    textFormat: Text.PlainText
                                    color: rootTriagePanel.tt.textColor
                                    font.pixelSize: rootTriagePanel.tt.smallPixelSize
                                    font.family: "monospace"
                                    elide: Text.ElideRight
                                }

                                Text {
                                    width: parent.width
                                    text: rootTriagePanel.eventTimeText(eventRow.modelData.ts) + "  ·  " + rootTriagePanel.eventMetaLine(eventRow.modelData)
                                    textFormat: Text.PlainText
                                    color: eventRow.modelData.ok ? rootTriagePanel.tt.faintColor : rootTriagePanel.tt.errorColor
                                    font.pixelSize: rootTriagePanel.tt.smallPixelSize - 1
                                    elide: Text.ElideRight
                                }
                            }

                            MouseArea {
                                id: eventMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: rootTriagePanel.service.copyEventCommand(eventRow.modelData)
                            }
                        }
                    }
                }
            }
        }

        // The footer: what else there is to do, and what ran last.
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 12
            opacity: rootTriagePanel.entrance.shown(7)

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8

                TriagePill {
                    tt: rootTriagePanel.tt
                    label: "Refresh"
                    tone: rootTriagePanel.tt.accentColor
                    onClicked: rootTriagePanel.service.refresh()
                }

                TriagePill {
                    visible: rootTriagePanel.service.activeCategory === "updates"
                    tt: rootTriagePanel.tt
                    label: "Update"
                    tone: rootTriagePanel.tt.accentColor
                    active: true
                    enabled: rootTriagePanel.canUpdate
                    onClicked: rootTriagePanel.updateRequested()
                }

                TriagePill {
                    tt: rootTriagePanel.tt
                    label: "Command events"
                    tone: rootTriagePanel.tt.accentColor
                    active: rootTriagePanel.commandEventsOpen
                    onClicked: rootTriagePanel.toggleCommandEvents()
                }

                TriagePill {
                    tt: rootTriagePanel.tt
                    label: "Export JSON"
                    tone: rootTriagePanel.tt.accentColor
                    onClicked: rootTriagePanel.service.exportJson()
                }

                TriagePill {
                    tt: rootTriagePanel.tt
                    label: "Export Markdown"
                    tone: rootTriagePanel.tt.accentColor
                    onClicked: rootTriagePanel.service.exportMarkdown()
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(implicitWidth, rootTriagePanel.tt.listCardWidth + rootTriagePanel.tt.packageCardWidth)
                elide: Text.ElideMiddle
                text: rootTriagePanel.eventLine()
                textFormat: Text.PlainText
                color: lastMouse.containsMouse ? rootTriagePanel.tt.accentColor : rootTriagePanel.tt.faintColor
                font.pixelSize: rootTriagePanel.tt.smallPixelSize
                font.family: "monospace"

                MouseArea {
                    id: lastMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: rootTriagePanel.service.copyLastCommand()
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "↑↓ choose   type to filter   Enter look closer   Ctrl+R refresh   Esc close"
                color: rootTriagePanel.tt.faintColor
                font.pixelSize: rootTriagePanel.tt.smallPixelSize
            }
        }
    }

    // --- wording ------------------------------------------------------------------------
    function selectedPackageName() {
        return service.selectedItem ? service.selectedItem.package || "No package chosen" : "No package chosen";
    }

    function selectedPackageDetails() {
        const found = service.packageDetails;

        return found && service.selectedItem && found.package === service.selectedItem.package ? found : null;
    }

    function selectedMeta() {
        const bits = [];

        if (details && details.version)
            bits.push(details.version);
        if (details && details.installReason)
            bits.push(String(details.installReason).toLowerCase());
        if (service.selectedItem && service.selectedItem.newVersion)
            bits.push("update to " + service.selectedItem.newVersion);
        return bits.join("  ·  ");
    }

    function packageDescription() {
        if (service.loadingDetails)
            return "Reading the package…";
        if (details && details.description)
            return details.description;
        return service.selectedItem ? "" : "Choose a package on the left.";
    }

    function currentDecisionText() {
        return service.selectedDecisionKind();
    }

    function currentDecisionLine() {
        const item = service.selectedItem;
        const latest = item && item.latestDecision ? item.latestDecision : null;

        if (!latest)
            return "none yet";
        return [tt.decisionLabel(String(latest.kind || "")), latest.ts ? "on " + Qt.formatDateTime(new Date(Number(latest.ts) * 1000), "d MMM") : "", latest.note ? "“" + String(latest.note) + "”" : ""].filter(part => part.length > 0).join("  ·  ");
    }

    function selectedDecisionHistory() {
        const item = service.selectedItem;

        return item && Array.isArray(item.decisions) ? item.decisions.slice().reverse() : [];
    }

    function decisionHistoryLine(entry) {
        if (!entry)
            return "";
        return decisionTimeText(entry.ts) + "   " + String(entry.kind || "none") + (entry.note ? "   " + String(entry.note) : "");
    }

    function decisionTimeText(ts) {
        return ts ? Qt.formatDateTime(new Date(Number(ts) * 1000), "d MMM HH:mm") : "unknown";
    }

    function eventTimeText(ts) {
        return ts ? Qt.formatDateTime(new Date(Number(ts) * 1000), "d MMM HH:mm:ss") : "unknown";
    }

    function eventMetaLine(event) {
        if (!event)
            return "";
        const code = event.exitCode === null || event.exitCode === undefined ? "no exit code" : "exit " + event.exitCode;

        return [event.ok ? "ok" : "failed", String(event.trigger || "manual"), String(event.risk || "unknown"), code, event.stderr ? String(event.stderr) : ""].filter(part => part.length > 0).join("  ·  ");
    }

    function eventLine() {
        const event = service.lastEvent;

        if (!event)
            return "No command has run yet.";
        const code = event.exitCode === null || event.exitCode === undefined ? "no exit code" : "exit " + event.exitCode;

        return "last: " + service.eventCommandLine(event) + "  ·  " + event.risk + "  ·  " + code + (event.stderr ? "  ·  " + event.stderr : "");
    }

    function toggleCommandEvents() {
        commandEventsOpen = !commandEventsOpen;
        if (commandEventsOpen)
            service.loadEvents();
    }
}
