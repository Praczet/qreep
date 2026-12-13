import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: rootQuestLogPanel

    required property QtObject theme
    required property var project
    required property var savedPosition
    required property int stackIndex

    signal closeRequested
    signal positionSaved(real x, real y)

    readonly property var snapshot: source.snapshot
    readonly property var activeQuests: snapshot?.groups.active ?? []
    readonly property var pausedQuests: snapshot?.groups.paused ?? []
    readonly property var doneQuests: snapshot?.groups.done ?? []
    readonly property var mainQuest: activeQuests[0] ?? null
    readonly property var blockers: snapshot?.blocked ?? []
    readonly property string blockerKey: JSON.stringify(blockers)
    enum Mode { Strip, Overview, Details }
    property int mode: QuestLogPanel.Overview
    readonly property bool compact: mode === QuestLogPanel.Strip
    readonly property bool expanded: mode === QuestLogPanel.Details
    readonly property var focusStep: mainQuest?.now ?? mainQuest?.next ?? null
    readonly property string focusLabel: focusStep?.status === "blocked" ? "Blocked" : mainQuest?.now ? "Now" : "Up next"
    readonly property color accent: blockers.length ? theme.warningColor : theme.primary
    readonly property int cardsPerRow: Math.max(1, Math.floor((width - 24) / 528))
    property real desiredX: savedPosition.x ?? Math.max(12, width - 512 - 24 - (stackIndex % cardsPerRow) * 528)
    property real desiredY: savedPosition.y ?? 64 + Math.floor(stackIndex / cardsPerRow) * 56
    property var openSections: ({})
    property var openQuests: ({})

    function toggleSection(section: string): void {
        openSections = Object.assign({}, openSections, { [section]: !openSections[section] });
    }

    function toggleQuest(quest: string): void {
        openQuests = Object.assign({}, openQuests, { [quest]: !openQuests[quest] });
    }
    property real attentionOpacity: 0

    onBlockerKeyChanged: {
        if (blockers.length > 0)
            attention.restart();
        else {
            attention.stop();
            attentionOpacity = 0;
        }
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    mask: Region { item: card }
    WlrLayershell.namespace: "qreep-questlog"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    QuestLogSource {
        id: source
        projectPath: rootQuestLogPanel.project?.path ?? ""
    }

    SequentialAnimation {
        id: attention
        loops: 3
        NumberAnimation { target: rootQuestLogPanel; property: "attentionOpacity"; from: 0; to: 0.24; duration: 400 }
        NumberAnimation { target: rootQuestLogPanel; property: "attentionOpacity"; to: 0; duration: 650 }
    }

    Rectangle {
        id: card

        width: Math.max(1, Math.min(rootQuestLogPanel.compact ? 416 : rootQuestLogPanel.expanded ? 580 : 512, parent.width - 24))
        height: Math.min(rootQuestLogPanel.compact ? 94 : header.height + body.contentHeight + 43, Math.max(1, parent.height - 24))
        x: Math.max(12, Math.min(rootQuestLogPanel.desiredX, parent.width - width - 12))
        y: Math.max(12, Math.min(rootQuestLogPanel.desiredY, parent.height - height - 12))
        radius: 16
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(rootQuestLogPanel.theme.surfaceContainerLow, 0.76) }
            GradientStop { position: 1; color: Qt.alpha(rootQuestLogPanel.theme.surfaceContainerLowest, 0.68) }
        }
        border.color: Qt.alpha(rootQuestLogPanel.accent, rootQuestLogPanel.blockers.length ? 0.85 : 0.36)

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: rootQuestLogPanel.theme.warningColor
            opacity: rootQuestLogPanel.attentionOpacity
        }

        Item {
            id: header

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: rootQuestLogPanel.compact ? 10 : 16
            height: 24

            DragHandler {
                id: drag

                target: null
                cursorShape: Qt.SizeAllCursor
                property real startX: 0
                property real startY: 0

                onActiveChanged: {
                    if (active) {
                        startX = card.x;
                        startY = card.y;
                    } else {
                        rootQuestLogPanel.desiredX = card.x;
                        rootQuestLogPanel.desiredY = card.y;
                        rootQuestLogPanel.positionSaved(card.x, card.y);
                    }
                }
                onActiveTranslationChanged: {
                    if (active) {
                        rootQuestLogPanel.desiredX = startX + activeTranslation.x;
                        rootQuestLogPanel.desiredY = startY + activeTranslation.y;
                    }
                }
            }

            RowLayout {
                anchors.fill: parent
                spacing: 6
                Text {
                    text: "◈"
                    color: rootQuestLogPanel.accent
                    font.pixelSize: 15
                }
                Label {
                    Layout.fillWidth: true
                    text: rootQuestLogPanel.project?.name ?? "QuestLog"
                    textFormat: Text.PlainText
                    color: rootQuestLogPanel.theme.secondary
                    font.pixelSize: 11
                    font.capitalization: Font.AllUppercase
                    font.letterSpacing: 1.25
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                Repeater {
                    model: [
                        { icon: "━", name: "Strip" },
                        { icon: "▣", name: "Overview" },
                        { icon: "↗", name: "Details" }
                    ]
                    QuestLogButton {
                        required property var modelData
                        required property int index
                        theme: rootQuestLogPanel.theme
                        iconOnly: true
                        selected: rootQuestLogPanel.mode === index
                        text: modelData.icon
                        Accessible.name: modelData.name
                        ToolTip.visible: hovered
                        ToolTip.delay: 450
                        ToolTip.text: modelData.name
                        onClicked: rootQuestLogPanel.mode = index
                    }
                }
                QuestLogButton {
                    theme: rootQuestLogPanel.theme
                    iconOnly: true
                    text: "×"
                    Accessible.name: "Close preview"
                    onClicked: rootQuestLogPanel.closeRequested()
                }
            }
        }

        RowLayout {
            visible: rootQuestLogPanel.compact
            anchors.top: header.bottom
            anchors.topMargin: 6
            anchors.left: header.left
            anchors.right: header.right
            spacing: 10

            QuestLogProgress {
                visible: rootQuestLogPanel.mainQuest !== null
                theme: rootQuestLogPanel.theme
                compact: true
                completed: rootQuestLogPanel.mainQuest?.completed ?? 0
                total: rootQuestLogPanel.mainQuest?.steps.length ?? 0
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3
                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: rootQuestLogPanel.mainQuest?.title ?? (rootQuestLogPanel.snapshot ? "No active quest" : "QuestLog")
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    color: rootQuestLogPanel.theme.on_surface
                }
                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: source.problem || (rootQuestLogPanel.blockers.length
                        ? "Blocked  ·  " + rootQuestLogPanel.blockers[0].title
                        : rootQuestLogPanel.focusStep ? rootQuestLogPanel.focusLabel + "  ·  " + rootQuestLogPanel.focusStep.title
                        : rootQuestLogPanel.snapshot?.updatedBy ?? "")
                    color: source.problem ? rootQuestLogPanel.theme.warningColor : rootQuestLogPanel.accent
                    font.pixelSize: 12
                }
            }
        }

        Flickable {
            id: body

            visible: !rootQuestLogPanel.compact
            anchors.top: header.bottom
            anchors.topMargin: 10
            anchors.left: header.left
            anchors.right: header.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 15
            contentWidth: width
            contentHeight: sections.height
            flickableDirection: Flickable.VerticalFlick
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            ScrollBar.vertical: ScrollBar {}

            Column {
                id: sections
                width: body.width - 6
                spacing: 12

                QuestLogLabel {
                    theme: rootQuestLogPanel.theme
                    visible: source.problem !== ""
                    color: rootQuestLogPanel.theme.warningColor
                    text: (rootQuestLogPanel.snapshot ? "Last good snapshot · " : "") + source.problem
                }

                Column {
                    width: parent.width
                    spacing: 8
                    visible: rootQuestLogPanel.blockers.length > 0

                    QuestLogLabel {
                        theme: rootQuestLogPanel.theme
                        color: theme.warningColor
                        font.weight: Font.DemiBold
                        text: rootQuestLogPanel.blockers.length === 1 ? "Blocked step" : rootQuestLogPanel.blockers.length + " blocked steps"
                    }

                    Repeater {
                        model: rootQuestLogPanel.expanded ? rootQuestLogPanel.blockers : rootQuestLogPanel.blockers.slice(0, 1)

                        Rectangle {
                            id: blockerRow

                            required property var modelData

                            width: parent.width
                            height: blockerContent.implicitHeight + 18
                            radius: 8
                            color: Qt.alpha(rootQuestLogPanel.theme.warningColor, 0.055)
                            border.color: Qt.alpha(rootQuestLogPanel.theme.warningColor, 0.22)

                            Column {
                                id: blockerContent

                                anchors.top: parent.top
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.margins: 10
                                spacing: 3

                                QuestLogLabel {
                                    theme: rootQuestLogPanel.theme
                                    text: blockerRow.modelData.title
                                    font.weight: Font.DemiBold
                                }
                                QuestLogLabel {
                                    theme: rootQuestLogPanel.theme
                                    color: theme.warningColor
                                    text: blockerRow.modelData.quest
                                    font.pixelSize: 11
                                }
                                QuestLogLabel {
                                    theme: rootQuestLogPanel.theme
                                    visible: rootQuestLogPanel.expanded
                                    subdued: true
                                    text: blockerRow.modelData.summary
                                }
                            }
                        }
                    }
                }

                RowLayout {
                    width: parent.width
                    visible: rootQuestLogPanel.snapshot !== null
                    spacing: 14
                    QuestLogProgress {
                        theme: rootQuestLogPanel.theme
                        visible: rootQuestLogPanel.mainQuest !== null
                        completed: rootQuestLogPanel.mainQuest?.completed ?? 0
                        total: rootQuestLogPanel.mainQuest?.steps.length ?? 0
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        QuestLogLabel {
                            Layout.fillWidth: true
                            theme: rootQuestLogPanel.theme
                            font.pixelSize: 21
                            font.weight: Font.DemiBold
                            text: rootQuestLogPanel.mainQuest?.title ?? "No active quest"
                        }
                        QuestLogLabel {
                            Layout.fillWidth: true
                            theme: rootQuestLogPanel.theme
                            subdued: true
                            text: {
                                const actor = rootQuestLogPanel.mainQuest?.actor ?? rootQuestLogPanel.snapshot?.updatedBy ?? "";
                                const timestamp = rootQuestLogPanel.mainQuest?.updatedAt ?? rootQuestLogPanel.snapshot?.updatedAt;
                                return actor.charAt(0).toUpperCase() + actor.slice(1)
                                    + (timestamp ? "  ·  " + Qt.formatDateTime(new Date(timestamp), "dd MMM · HH:mm") : "");
                            }
                        }
                    }
                }

                Rectangle {
                    width: parent.width
                    height: stepContent.implicitHeight + 22
                    radius: 10
                    visible: rootQuestLogPanel.focusStep !== null
                    color: Qt.alpha(Qt.darker(rootQuestLogPanel.theme.surfaceContainerLowest, 1.35), 0.42)
                    border.color: Qt.alpha(rootQuestLogPanel.accent, 0.26)

                    Column {
                        id: stepContent
                        x: 12
                        y: 11
                        width: parent.width - 24
                        spacing: 5
                        QuestLogLabel {
                            theme: rootQuestLogPanel.theme
                            color: rootQuestLogPanel.accent
                            text: rootQuestLogPanel.focusLabel
                            font.capitalization: Font.AllUppercase
                            font.letterSpacing: 1.2
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                        }
                        QuestLogLabel {
                            theme: rootQuestLogPanel.theme
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                            text: rootQuestLogPanel.focusStep?.title ?? ""
                        }
                        QuestLogLabel {
                            theme: rootQuestLogPanel.theme
                            subdued: true
                            text: rootQuestLogPanel.focusStep?.summary ?? ""
                        }
                    }
                }

                QuestLogLabel {
                    theme: rootQuestLogPanel.theme
                    visible: rootQuestLogPanel.expanded && rootQuestLogPanel.mainQuest?.now != null && rootQuestLogPanel.mainQuest?.next != null
                    text: visible ? "Next  ·  " + rootQuestLogPanel.mainQuest.next.title + "\n" + rootQuestLogPanel.mainQuest.next.summary : ""
                }

                QuestLogLabel {
                    theme: rootQuestLogPanel.theme
                    visible: !!rootQuestLogPanel.mainQuest?.note
                    subdued: true
                    text: rootQuestLogPanel.mainQuest?.note ?? ""
                }

                Column {
                    width: parent.width
                    spacing: 8
                    visible: rootQuestLogPanel.snapshot !== null
                    RowLayout {
                        width: parent.width
                        spacing: 4
                        Repeater {
                            model: [
                                { count: rootQuestLogPanel.activeQuests.length, tint: rootQuestLogPanel.theme.primary },
                                { count: rootQuestLogPanel.pausedQuests.length, tint: rootQuestLogPanel.theme.warningColor },
                                { count: rootQuestLogPanel.doneQuests.length, tint: rootQuestLogPanel.theme.successColor }
                            ]
                            Rectangle {
                                required property var modelData
                                visible: modelData.count > 0
                                Layout.fillWidth: true
                                Layout.preferredWidth: modelData.count * 10
                                Layout.minimumWidth: 3
                                implicitHeight: 3
                                radius: 2
                                color: modelData.tint
                            }
                        }
                    }
                    QuestLogLabel {
                        theme: rootQuestLogPanel.theme
                        subdued: true
                        text: rootQuestLogPanel.activeQuests.length + " active  ·  " + rootQuestLogPanel.pausedQuests.length
                            + " paused  ·  " + rootQuestLogPanel.doneQuests.length + " done"
                    }
                }

                Repeater {
                    model: rootQuestLogPanel.expanded ? [
                        { title: "Main quest steps", quests: rootQuestLogPanel.mainQuest ? [rootQuestLogPanel.mainQuest] : [], showTitle: false },
                        { title: "Side quests", quests: rootQuestLogPanel.activeQuests.slice(1), showTitle: true },
                        { title: "Paused", quests: rootQuestLogPanel.pausedQuests, showTitle: true },
                        { title: "Completed", quests: rootQuestLogPanel.doneQuests, showTitle: true }
                    ] : []
                    Column {
                        id: group

                        required property var modelData
                        width: parent.width
                        spacing: 4
                        visible: modelData.quests.length > 0
                        readonly property bool opened: !!rootQuestLogPanel.openSections[modelData.title]

                        QuestLogButton {
                            width: parent.width
                            theme: rootQuestLogPanel.theme
                            text: (group.opened ? "▾  " : "▸  ") + group.modelData.title
                                + (group.modelData.showTitle ? " (" + group.modelData.quests.length + ")" : "")
                            onClicked: rootQuestLogPanel.toggleSection(group.modelData.title)
                        }

                        Repeater {
                            model: group.opened ? group.modelData.quests : []
                            Column {
                                id: questRow

                                required property var modelData
                                readonly property bool opened: !group.modelData.showTitle || !!rootQuestLogPanel.openQuests[modelData.id]
                                width: parent.width
                                spacing: 4

                                QuestLogButton {
                                    visible: group.modelData.showTitle
                                    width: parent.width
                                    theme: rootQuestLogPanel.theme
                                    text: (questRow.opened ? "▾  " : "▸  ") + questRow.modelData.title + " · "
                                        + questRow.modelData.completed + "/" + questRow.modelData.steps.length
                                    onClicked: rootQuestLogPanel.toggleQuest(questRow.modelData.id)
                                }

                                QuestLogLabel {
                                    theme: rootQuestLogPanel.theme
                                    subdued: true
                                    visible: questRow.opened && group.modelData.showTitle
                                    text: questRow.modelData.actor + (questRow.modelData.note ? " · " + questRow.modelData.note : "")
                                }

                                Repeater {
                                    model: questRow.opened ? questRow.modelData.steps : []
                                    QuestLogLabel {
                                        required property var modelData
                                        theme: rootQuestLogPanel.theme
                                        color: modelData.status === "blocked" ? theme.warningColor : theme.on_surface
                                        text: modelData.title + " · " + modelData.status + "\n" + modelData.summary
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
