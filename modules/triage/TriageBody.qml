import QtQuick
import "../../components" as Components

// Everything Triage shows, without a frame: the counts, the list, the chosen package
// and the footer. TriagePanel hosts it as a full-screen page, TriageWindow as a normal
// window; Ctrl+Enter asks the controller to swap them. State that should survive the
// swap lives in TriageService, not here.
Item {
    id: rootTriageBody

    required property QtObject theme
    required property QtObject service
    property bool canUpdate: false
    // A normal window: the cards fill it instead of the page scaling to fit the screen.
    property bool windowed: false
    // The page drives this; the window leaves it at rest (Hyprland animates windows).
    property Components.QreepEntrance entrance: Components.QreepEntrance {
        presence: 1
        slots: 8
    }

    property bool decisionHistoryOpen: false
    property bool commandEventsOpen: false

    signal closeRequested
    signal updateRequested
    signal modeToggleRequested

    readonly property QtObject tt: theme.modules.triage
    readonly property var details: selectedPackageDetails()
    readonly property var categories: [
        { "key": "updates", "label": "updates" },
        { "key": "orphans", "label": "orphans" },
        { "key": "dependencies", "label": "dependencies" },
        { "key": "explicit", "label": "explicit" },
        { "key": "total", "label": "installed" }
    ]
    readonly property int margin: windowed ? tt.windowMargin : tt.pageMargin

    function focusSearch() {
        searchInput.forceActiveFocus();
    }

    Shortcut {
        sequences: ["Ctrl+Return", "Ctrl+Enter"]
        context: Qt.WindowShortcut
        onActivated: rootTriageBody.modeToggleRequested()
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        onActivated: {
            if (rootTriageBody.commandEventsOpen)
                rootTriageBody.commandEventsOpen = false;
            else if (neighbourhood.expanded.length > 0)
                neighbourhood.expanded = "";
            else
                rootTriageBody.closeRequested();
        }
    }

    Shortcut {
        sequence: "Return"
        context: Qt.WindowShortcut
        onActivated: rootTriageBody.service.inspectSelected()
    }

    Shortcut {
        sequence: "Ctrl+R"
        context: Qt.WindowShortcut
        onActivated: rootTriageBody.service.refresh()
    }

    Connections {
        target: rootTriageBody.service

        function onSelectedItemChanged() {
            rootTriageBody.decisionHistoryOpen = false;
        }
    }

    // --- the page ---------------------------------------------------------------------
    Column {
        id: page

        // The page keeps its drawn size and scales to fit the screen; the window
        // fills itself instead, so the text keeps its size when the window is small.
        readonly property real fillWidth: rootTriageBody.width - rootTriageBody.margin * 2
        readonly property real cardsHeight: rootTriageBody.windowed ? Math.max(320, rootTriageBody.height - rootTriageBody.margin * 2 - counts.height - footer.height - spacing * 2) : rootTriageBody.tt.cardHeight

        x: (rootTriageBody.width - width) / 2
        y: (rootTriageBody.height - height) / 2
        width: rootTriageBody.windowed ? fillWidth : implicitWidth
        spacing: rootTriageBody.windowed ? 18 : 36
        scale: rootTriageBody.windowed ? 1 : Math.min(1, (rootTriageBody.width - rootTriageBody.tt.pageMargin * 2) / implicitWidth, (rootTriageBody.height - rootTriageBody.tt.pageMargin * 2) / implicitHeight)

        // Five counts. Each one is a category: click it to list those packages.
        Column {
            id: counts

            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: rootTriageBody.windowed ? rootTriageBody.tt.windowNumberGap : rootTriageBody.tt.numberGap

                Repeater {
                    model: rootTriageBody.categories

                    Column {
                        id: number

                        required property var modelData
                        required property int index

                        readonly property bool active: rootTriageBody.service.activeCategory === modelData.key
                        readonly property string value: rootTriageBody.service.summaryCount(modelData.key)
                        readonly property string problem: rootTriageBody.service.summaryError(modelData.key)

                        opacity: rootTriageBody.entrance.shown(index)
                        transform: Translate {
                            y: -rootTriageBody.entrance.rise(number.index) / 2
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: /^\d+$/.test(number.value) ? String(rootTriageBody.entrance.count(Number(number.value), number.index)) : number.value
                            color: number.value === "!" ? rootTriageBody.tt.errorColor : number.active ? rootTriageBody.tt.accentColor : numberMouse.containsMouse ? rootTriageBody.tt.textColor : rootTriageBody.tt.dimColor
                            font.pixelSize: rootTriageBody.windowed ? rootTriageBody.tt.windowNumberPixelSize : rootTriageBody.tt.numberPixelSize
                            font.weight: Font.Light

                            // The whole count: the number and, by the margin, its name under it.
                            MouseArea {
                                id: numberMouse

                                anchors.fill: parent
                                anchors.margins: -12
                                anchors.bottomMargin: -36
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: rootTriageBody.service.setCategory(number.modelData.key)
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
                            color: number.problem.length > 0 ? rootTriageBody.tt.warningColor : rootTriageBody.tt.dimColor
                            font.pixelSize: rootTriageBody.tt.captionPixelSize
                        }

                        // The chosen one wears a small mark under its name.
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: number.active ? 22 : 0
                            height: 3
                            radius: 1.5
                            color: rootTriageBody.tt.accentColor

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
                opacity: rootTriageBody.entrance.shown(4)
                text: rootTriageBody.service.error.length > 0 ? rootTriageBody.service.error : rootTriageBody.service.status
                color: rootTriageBody.service.error.length > 0 ? rootTriageBody.tt.errorColor : rootTriageBody.tt.faintColor
                font.pixelSize: rootTriageBody.tt.smallPixelSize
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: rootTriageBody.tt.gap

            // --- the list -------------------------------------------------------------
            Rectangle {
                id: listCard

                width: rootTriageBody.windowed ? Math.min(rootTriageBody.tt.listCardWidth, (page.fillWidth - rootTriageBody.tt.gap) * 0.42) : rootTriageBody.tt.listCardWidth
                height: page.cardsHeight
                radius: rootTriageBody.tt.radius
                color: rootTriageBody.tt.cardColor
                border.width: 1
                border.color: rootTriageBody.tt.borderColor
                opacity: rootTriageBody.entrance.shown(5)
                scale: rootTriageBody.entrance.scale(5)
                transform: Translate {
                    y: rootTriageBody.entrance.rise(5)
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
                    anchors.margins: rootTriageBody.tt.padding
                    spacing: 14

                    Item {
                        width: parent.width
                        height: 18

                        Text {
                            text: rootTriageBody.service.categoryLabel(rootTriageBody.service.activeCategory).toUpperCase()
                            color: rootTriageBody.tt.dimColor
                            font.pixelSize: rootTriageBody.tt.headingPixelSize
                            font.weight: Font.DemiBold
                            font.letterSpacing: 1.5
                        }

                        Text {
                            anchors.right: parent.right
                            text: rootTriageBody.service.filteredItems.length + " shown"
                            color: rootTriageBody.tt.faintColor
                            font.pixelSize: rootTriageBody.tt.smallPixelSize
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

                                tt: rootTriageBody.tt
                                label: modelData.label
                                count: String(rootTriageBody.service.decisionCount(modelData.filter))
                                tone: modelData.filter === "all" || modelData.filter === "none" ? rootTriageBody.tt.accentColor : rootTriageBody.tt.decisionColor(modelData.filter)
                                active: rootTriageBody.service.activeDecisionFilter === modelData.filter
                                onClicked: rootTriageBody.service.setDecisionFilter(modelData.filter)
                            }
                        }
                    }

                    Rectangle {
                        width: parent.width
                        height: 40
                        radius: 20
                        color: rootTriageBody.tt.fieldColor
                        border.width: 1
                        border.color: searchInput.activeFocus ? Qt.alpha(rootTriageBody.tt.accentColor, 0.6) : rootTriageBody.tt.borderColor

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            x: 18
                            visible: searchInput.text.length === 0
                            text: "type to filter by name, source or decision"
                            color: rootTriageBody.tt.faintColor
                            font.pixelSize: rootTriageBody.tt.smallPixelSize
                        }

                        TextInput {
                            id: searchInput

                            anchors.fill: parent
                            anchors.leftMargin: 18
                            anchors.rightMargin: 18
                            text: rootTriageBody.service.searchText
                            color: rootTriageBody.tt.textColor
                            selectionColor: Qt.alpha(rootTriageBody.tt.accentColor, 0.4)
                            font.pixelSize: rootTriageBody.tt.bodyPixelSize
                            verticalAlignment: TextInput.AlignVCenter
                            clip: true

                            onTextEdited: rootTriageBody.service.searchText = text

                            Keys.onPressed: event => {
                                if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab) {
                                    packageList.forceActiveFocus();
                                    event.accepted = true;
                                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                    rootTriageBody.service.inspectSelected();
                                    event.accepted = true;
                                }
                            }
                        }
                    }
                }

                Text {
                    anchors.centerIn: packageList
                    visible: rootTriageBody.service.filteredItems.length === 0
                    width: packageList.width - 40
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: rootTriageBody.service.loadingDecisions ? "Reading packages…" : "Nothing here with this filter."
                    color: rootTriageBody.tt.faintColor
                    font.pixelSize: rootTriageBody.tt.bodyPixelSize
                }

                ListView {
                    id: packageList

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: listTop.bottom
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: rootTriageBody.tt.padding - 10
                    anchors.rightMargin: rootTriageBody.tt.padding - 10
                    anchors.topMargin: 12
                    anchors.bottomMargin: rootTriageBody.tt.padding - 10
                    model: rootTriageBody.service.filteredItems
                    currentIndex: rootTriageBody.service.selectedIndex
                    clip: true
                    spacing: 2
                    boundsBehavior: Flickable.StopAtBounds
                    highlightFollowsCurrentItem: false

                    onCurrentIndexChanged: rootTriageBody.service.setSelection(currentIndex)

                    // One shape that glides to the chosen row.
                    highlight: Rectangle {
                        width: packageList.width
                        height: rootTriageBody.tt.rowHeight
                        y: packageList.currentItem ? packageList.currentItem.y : 0
                        radius: rootTriageBody.tt.rowRadius
                        color: rootTriageBody.tt.glideColor
                        visible: packageList.currentIndex >= 0

                        Behavior on y {
                            SpringAnimation {
                                spring: rootTriageBody.tt.glideSpring
                                damping: rootTriageBody.tt.glideDamping
                            }
                        }
                    }

                    delegate: TriageCard {
                        required property var modelData
                        required property int index

                        tt: rootTriageBody.tt
                        itemData: modelData
                        selected: rootTriageBody.service.selectedIndex === index

                        onClicked: rootTriageBody.service.setSelection(index)
                        onInspectRequested: {
                            rootTriageBody.service.setSelection(index);
                            rootTriageBody.service.inspectSelected();
                        }
                    }

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            rootTriageBody.service.inspectSelected();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Up) {
                            if (rootTriageBody.service.selectedIndex <= 0)
                                searchInput.forceActiveFocus();
                            else
                                rootTriageBody.service.moveSelection(-1);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Down) {
                            rootTriageBody.service.moveSelection(1);
                            event.accepted = true;
                        } else if (event.text && event.text.length === 1 && event.text >= " ") {
                            searchInput.forceActiveFocus();
                            searchInput.insert(searchInput.cursorPosition, event.text);
                            rootTriageBody.service.searchText = searchInput.text;
                            event.accepted = true;
                        }
                    }
                }
            }

            // --- the package, or the command events ------------------------------------
            Rectangle {
                id: packageCard

                width: rootTriageBody.windowed ? page.fillWidth - rootTriageBody.tt.gap - listCard.width : rootTriageBody.tt.packageCardWidth
                height: page.cardsHeight
                radius: rootTriageBody.tt.radius
                color: rootTriageBody.tt.cardColor
                border.width: 1
                border.color: rootTriageBody.commandEventsOpen ? Qt.alpha(rootTriageBody.tt.accentColor, 0.5) : rootTriageBody.tt.borderColor
                opacity: rootTriageBody.entrance.shown(6)
                scale: rootTriageBody.entrance.scale(6)
                transform: Translate {
                    y: rootTriageBody.entrance.rise(6)
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: mouse => mouse.accepted = true
                }

                // The package.
                Item {
                    visible: !rootTriageBody.commandEventsOpen
                    anchors.fill: parent
                    anchors.margins: rootTriageBody.tt.padding

                    Column {
                        id: packageTop

                        width: parent.width
                        spacing: 8

                        Text {
                            width: parent.width
                            text: rootTriageBody.selectedPackageName()
                            textFormat: Text.PlainText
                            color: rootTriageBody.service.selectedItem ? rootTriageBody.tt.textColor : rootTriageBody.tt.faintColor
                            font.pixelSize: rootTriageBody.tt.namePixelSize
                            font.weight: Font.Light
                            elide: Text.ElideRight
                        }

                        Text {
                            visible: text.length > 0
                            text: rootTriageBody.selectedMeta()
                            textFormat: Text.PlainText
                            color: rootTriageBody.tt.dimColor
                            font.pixelSize: rootTriageBody.tt.smallPixelSize
                        }

                        Text {
                            width: parent.width
                            visible: text.length > 0
                            text: rootTriageBody.packageDescription()
                            textFormat: Text.PlainText
                            color: rootTriageBody.tt.textColor
                            font.pixelSize: rootTriageBody.tt.bodyPixelSize
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }

                        Text {
                            visible: rootTriageBody.details !== null && String(rootTriageBody.details.url || "").length > 0
                            text: rootTriageBody.details ? String(rootTriageBody.details.url || "") : ""
                            textFormat: Text.PlainText
                            color: rootTriageBody.tt.accentColor
                            font.pixelSize: rootTriageBody.tt.smallPixelSize
                            font.underline: urlMouse.containsMouse

                            MouseArea {
                                id: urlMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Qt.openUrlExternally(rootTriageBody.details.url)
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

                            visible: rootTriageBody.details !== null
                            anchors.centerIn: parent
                            width: parent.width
                            height: expanded.length > 0 ? parent.height : Math.min(parent.height, rootTriageBody.tt.neighbourhoodHeight)
                            tt: rootTriageBody.tt
                            packageName: rootTriageBody.details ? rootTriageBody.details.package : ""
                            requiredBy: rootTriageBody.details && Array.isArray(rootTriageBody.details.requiredBy) ? rootTriageBody.details.requiredBy : []
                            requires: rootTriageBody.details && Array.isArray(rootTriageBody.details.requires) ? rootTriageBody.details.requires : []
                            explicitlyInstalled: rootTriageBody.details !== null && String(rootTriageBody.details.installReason || "").toLowerCase().indexOf("explicit") !== -1
                            onPicked: name => rootTriageBody.service.focusPackage(name)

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
                            visible: rootTriageBody.details === null && rootTriageBody.service.selectedItem !== null
                            anchors.centerIn: parent
                            spacing: 12

                            TriagePill {
                                anchors.horizontalCenter: parent.horizontalCenter
                                tt: rootTriageBody.tt
                                label: rootTriageBody.service.loadingDetails ? "Looking…" : "Look closer  ↵"
                                tone: rootTriageBody.tt.accentColor
                                active: true
                                enabled: !rootTriageBody.service.loadingDetails
                                implicitHeight: 40
                                onClicked: rootTriageBody.service.inspectSelected()
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 420
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.Wrap
                                text: "Reads pacman -Qi and pactree for this package. Each look is written to the Triage history, so the arrow keys do not do it for you."
                                color: rootTriageBody.tt.faintColor
                                font.pixelSize: rootTriageBody.tt.smallPixelSize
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
                        enabled: rootTriageBody.service.selectedItem !== null
                        opacity: enabled ? 1 : 0.4

                        Rectangle {
                            width: parent.width
                            height: 1
                            color: rootTriageBody.tt.borderColor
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
                                    color: rootTriageBody.tt.dimColor
                                    font.pixelSize: rootTriageBody.tt.headingPixelSize
                                    font.weight: Font.DemiBold
                                    font.letterSpacing: 1.5
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: rootTriageBody.currentDecisionLine()
                                    textFormat: Text.PlainText
                                    color: rootTriageBody.tt.decisionColor(rootTriageBody.currentDecisionText())
                                    font.pixelSize: rootTriageBody.tt.smallPixelSize
                                }
                            }

                            TriagePill {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                tt: rootTriageBody.tt
                                label: "History"
                                count: String(rootTriageBody.selectedDecisionHistory().length)
                                tone: rootTriageBody.tt.accentColor
                                active: rootTriageBody.decisionHistoryOpen
                                onClicked: rootTriageBody.decisionHistoryOpen = !rootTriageBody.decisionHistoryOpen
                            }
                        }

                        // The note for the next decision, or the past ones.
                        Rectangle {
                            width: parent.width
                            height: 64
                            radius: 16
                            color: rootTriageBody.tt.fieldColor
                            border.width: 1
                            border.color: noteInput.activeFocus ? Qt.alpha(rootTriageBody.tt.accentColor, 0.6) : rootTriageBody.tt.borderColor
                            clip: true

                            Text {
                                visible: !rootTriageBody.decisionHistoryOpen && noteInput.text.length === 0
                                x: 16
                                y: 12
                                text: "a note for the decision (optional)"
                                color: rootTriageBody.tt.faintColor
                                font.pixelSize: rootTriageBody.tt.smallPixelSize
                            }

                            TextInput {
                                id: noteInput

                                visible: !rootTriageBody.decisionHistoryOpen
                                anchors.fill: parent
                                anchors.margins: 12
                                anchors.leftMargin: 16
                                text: rootTriageBody.service.noteText
                                color: rootTriageBody.tt.textColor
                                selectionColor: Qt.alpha(rootTriageBody.tt.accentColor, 0.4)
                                font.pixelSize: rootTriageBody.tt.bodyPixelSize
                                wrapMode: TextInput.Wrap
                                clip: true

                                onTextEdited: rootTriageBody.service.noteText = text
                            }

                            ListView {
                                visible: rootTriageBody.decisionHistoryOpen
                                anchors.fill: parent
                                anchors.margins: 10
                                anchors.leftMargin: 16
                                model: rootTriageBody.selectedDecisionHistory()
                                clip: true
                                spacing: 3
                                boundsBehavior: Flickable.StopAtBounds

                                delegate: Text {
                                    required property var modelData

                                    width: ListView.view.width
                                    text: rootTriageBody.decisionHistoryLine(modelData)
                                    textFormat: Text.PlainText
                                    color: rootTriageBody.tt.decisionColor(String(modelData.kind || ""))
                                    font.pixelSize: rootTriageBody.tt.smallPixelSize
                                    elide: Text.ElideRight
                                }
                            }

                            Text {
                                visible: rootTriageBody.decisionHistoryOpen && rootTriageBody.selectedDecisionHistory().length === 0
                                x: 16
                                y: 12
                                text: "No decisions about this package yet."
                                color: rootTriageBody.tt.faintColor
                                font.pixelSize: rootTriageBody.tt.smallPixelSize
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

                                    tt: rootTriageBody.tt
                                    label: modelData.label
                                    tone: modelData.kind === "skip" ? rootTriageBody.tt.textColor : rootTriageBody.tt.decisionColor(modelData.kind)
                                    active: rootTriageBody.currentDecisionText() === modelData.kind
                                    enabled: !rootTriageBody.service.writingDecision
                                    implicitHeight: 36
                                    onClicked: rootTriageBody.service.decideSelected(modelData.kind)
                                }
                            }
                        }
                    }
                }

                // The command events, in place of the package.
                Item {
                    visible: rootTriageBody.commandEventsOpen
                    anchors.fill: parent
                    anchors.margins: rootTriageBody.tt.padding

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
                                color: rootTriageBody.tt.dimColor
                                font.pixelSize: rootTriageBody.tt.headingPixelSize
                                font.weight: Font.DemiBold
                                font.letterSpacing: 1.5
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: rootTriageBody.service.loadingEvents ? "reading…" : rootTriageBody.service.commandEvents.length + " recent  ·  click one to copy its command"
                                color: rootTriageBody.tt.faintColor
                                font.pixelSize: rootTriageBody.tt.smallPixelSize
                            }
                        }

                        Row {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 6

                            TriagePill {
                                tt: rootTriageBody.tt
                                label: "Refresh"
                                tone: rootTriageBody.tt.accentColor
                                onClicked: rootTriageBody.service.loadEvents()
                            }

                            TriagePill {
                                tt: rootTriageBody.tt
                                label: "Back"
                                tone: rootTriageBody.tt.accentColor
                                onClicked: rootTriageBody.commandEventsOpen = false
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: !rootTriageBody.service.loadingEvents && rootTriageBody.service.commandEvents.length === 0
                        text: "No command events recorded yet."
                        color: rootTriageBody.tt.faintColor
                        font.pixelSize: rootTriageBody.tt.bodyPixelSize
                    }

                    ListView {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: eventsTop.bottom
                        anchors.bottom: parent.bottom
                        anchors.topMargin: 16
                        model: rootTriageBody.service.commandEvents
                        clip: true
                        spacing: 4
                        boundsBehavior: Flickable.StopAtBounds

                        delegate: Rectangle {
                            id: eventRow

                            required property var modelData

                            width: ListView.view.width
                            height: 56
                            radius: 14
                            color: eventMouse.containsMouse ? rootTriageBody.tt.fieldColor : "transparent"

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                x: 12
                                width: 8
                                height: 8
                                radius: 4
                                color: eventRow.modelData.ok ? rootTriageBody.tt.successColor : rootTriageBody.tt.errorColor
                            }

                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                x: 32
                                width: parent.width - 44
                                spacing: 3

                                Text {
                                    width: parent.width
                                    text: rootTriageBody.service.eventCommandLine(eventRow.modelData)
                                    textFormat: Text.PlainText
                                    color: rootTriageBody.tt.textColor
                                    font.pixelSize: rootTriageBody.tt.smallPixelSize
                                    font.family: "monospace"
                                    elide: Text.ElideRight
                                }

                                Text {
                                    width: parent.width
                                    text: rootTriageBody.eventTimeText(eventRow.modelData.ts) + "  ·  " + rootTriageBody.eventMetaLine(eventRow.modelData)
                                    textFormat: Text.PlainText
                                    color: eventRow.modelData.ok ? rootTriageBody.tt.faintColor : rootTriageBody.tt.errorColor
                                    font.pixelSize: rootTriageBody.tt.smallPixelSize - 1
                                    elide: Text.ElideRight
                                }
                            }

                            MouseArea {
                                id: eventMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: rootTriageBody.service.copyEventCommand(eventRow.modelData)
                            }
                        }
                    }
                }
            }
        }

        // The footer: what else there is to do, and what ran last.
        Column {
            id: footer

            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 12
            opacity: rootTriageBody.entrance.shown(7)

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8

                TriagePill {
                    tt: rootTriageBody.tt
                    label: "Refresh"
                    tone: rootTriageBody.tt.accentColor
                    onClicked: rootTriageBody.service.refresh()
                }

                TriagePill {
                    visible: rootTriageBody.service.activeCategory === "updates"
                    tt: rootTriageBody.tt
                    label: "Update"
                    tone: rootTriageBody.tt.accentColor
                    active: true
                    enabled: rootTriageBody.canUpdate
                    onClicked: rootTriageBody.updateRequested()
                }

                TriagePill {
                    tt: rootTriageBody.tt
                    label: "Command events"
                    tone: rootTriageBody.tt.accentColor
                    active: rootTriageBody.commandEventsOpen
                    onClicked: rootTriageBody.toggleCommandEvents()
                }

                TriagePill {
                    tt: rootTriageBody.tt
                    label: "Export JSON"
                    tone: rootTriageBody.tt.accentColor
                    onClicked: rootTriageBody.service.exportJson()
                }

                TriagePill {
                    tt: rootTriageBody.tt
                    label: "Export Markdown"
                    tone: rootTriageBody.tt.accentColor
                    onClicked: rootTriageBody.service.exportMarkdown()
                }

                TriagePill {
                    tt: rootTriageBody.tt
                    label: rootTriageBody.windowed ? "⤢  Full screen" : "⤡  Window"
                    tone: rootTriageBody.tt.accentColor
                    onClicked: rootTriageBody.modeToggleRequested()
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(implicitWidth, rootTriageBody.windowed ? page.fillWidth : rootTriageBody.tt.listCardWidth + rootTriageBody.tt.packageCardWidth)
                elide: Text.ElideMiddle
                text: rootTriageBody.eventLine()
                textFormat: Text.PlainText
                color: lastMouse.containsMouse ? rootTriageBody.tt.accentColor : rootTriageBody.tt.faintColor
                font.pixelSize: rootTriageBody.tt.smallPixelSize
                font.family: "monospace"

                MouseArea {
                    id: lastMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: rootTriageBody.service.copyLastCommand()
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "↑↓ choose   type to filter   Enter look closer   Ctrl+R refresh   Ctrl+Enter " + (rootTriageBody.windowed ? "full screen" : "window") + "   Esc close"
                color: rootTriageBody.tt.faintColor
                font.pixelSize: rootTriageBody.tt.smallPixelSize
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
