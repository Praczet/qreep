import QtQuick
import "../questlog" as QuestLogModule

// The top of every page: its name and a few big numbers. A project adds "where was I?":
// the year as a wave, and the step of the quest you are at.
Column {
    id: rootPlacesTop

    required property QtObject theme
    required property QtObject service
    required property QtObject numbers
    property QtObject questLogController: null
    property bool questSelected: false

    readonly property QtObject pt: theme.modules.places
    readonly property var project: service.selected
    readonly property var summary: service.selectedSummary
    readonly property bool hasGit: summary !== null && summary.git
    // The project's quests as the journal sees them, or null without an active one.
    readonly property var questCard: {
        const log = questLogController && project ? questLogController.logs.find(entry => entry.id === project.id) : null;
        return log ? questLogController.numbers.cards([log])[0] ?? null : null;
    }
    readonly property var activeQuest: questCard ? questLogController.numbers.newest(questCard) : null
    readonly property var facts: project && project.kind === "place" ? placeFacts() : projectFacts()

    readonly property real factsWidth: factsRow.width

    signal questChosen

    spacing: pt.pageGap

    Item {
        width: parent.width
        height: icon.height

        PlacesIcon {
            id: icon

            width: rootPlacesTop.pt.projectIconSize
            height: width
            source: rootPlacesTop.service.iconSource(rootPlacesTop.project)
            glyph: rootPlacesTop.project ? rootPlacesTop.project.icon : ""
            tint: !rootPlacesTop.project || rootPlacesTop.project.tint !== false
            name: rootPlacesTop.project ? rootPlacesTop.project.name : ""
            color: rootPlacesTop.pt.accentColor
            fontFamily: rootPlacesTop.theme.iconFontFamily
        }

        Column {
            anchors {
                left: icon.right
                leftMargin: 22
                right: parent.right
                verticalCenter: parent.verticalCenter
            }
            spacing: 2

            Text {
                width: parent.width
                text: rootPlacesTop.project ? rootPlacesTop.project.name : ""
                color: rootPlacesTop.pt.primaryTextColor
                font.pixelSize: rootPlacesTop.pt.projectPixelSize
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Text {
                readonly property bool dirty: rootPlacesTop.hasGit && rootPlacesTop.summary.changed > 0
                readonly property bool missing: rootPlacesTop.summary !== null && rootPlacesTop.summary.missing

                width: parent.width
                text: missing ? "The folder is gone: " + rootPlacesTop.project.displayPath : rootPlacesTop.hasGit ? rootPlacesTop.summary.branch + "  ·  " + (dirty ? rootPlacesTop.summary.changed + " changed" : "clean") : rootPlacesTop.service.description()
                textFormat: Text.PlainText
                color: missing ? rootPlacesTop.pt.errorColor : dirty ? rootPlacesTop.pt.warningColor : rootPlacesTop.pt.secondaryTextColor
                font.pixelSize: rootPlacesTop.pt.captionPixelSize
                elide: Text.ElideRight
            }
        }
    }

    Row {
        id: factsRow

        visible: rootPlacesTop.facts.length > 0
        spacing: 56

        Repeater {
            model: rootPlacesTop.facts

            Column {
                id: fact

                required property var modelData

                Text {
                    text: fact.modelData.value
                    color: fact.modelData.tone
                    font.pixelSize: rootPlacesTop.pt.numberPixelSize
                    font.weight: Font.Light
                }

                Text {
                    width: Math.min(implicitWidth, 240)
                    text: fact.modelData.label
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: rootPlacesTop.pt.secondaryTextColor
                    font.pixelSize: rootPlacesTop.pt.captionPixelSize
                }
            }
        }
    }

    PlacesYear {
        visible: rootPlacesTop.hasGit
        width: parent.width
        pt: rootPlacesTop.pt
        numbers: rootPlacesTop.numbers
        service: rootPlacesTop.service
        times: rootPlacesTop.service.detail.activityTimes
    }

    Loader {
        active: rootPlacesTop.activeQuest !== null
        visible: active
        width: parent.width

        sourceComponent: Rectangle {
            id: questRow

            readonly property var quest: rootPlacesTop.activeQuest
            readonly property int current: quest ? rootPlacesTop.questLogController.numbers.currentStep(quest) : -1
            readonly property var step: current < 0 ? null : quest.steps[current]

            height: 72
            radius: rootPlacesTop.pt.cardRadius
            color: rootPlacesTop.questSelected ? rootPlacesTop.pt.selectedRowColor : questMouse.containsMouse ? rootPlacesTop.pt.hoveredRowColor : "transparent"
            border.width: rootPlacesTop.questSelected ? 1 : 0
            border.color: rootPlacesTop.pt.selectedBorderColor

            QuestLogModule.QuestLogWave {
                id: questWave

                x: 4
                anchors.verticalCenter: parent.verticalCenter
                width: rootPlacesTop.pt.questWaveWidth
                height: 48
                qt: rootPlacesTop.theme.modules.questlog
                numbers: rootPlacesTop.questLogController.numbers
                quest: questRow.quest ?? ({ steps: [] })
                questKey: rootPlacesTop.project.id + "/" + (questRow.quest?.id ?? "")
            }

            Column {
                anchors {
                    left: questWave.right
                    leftMargin: 22
                    right: parent.right
                    rightMargin: 16
                    verticalCenter: parent.verticalCenter
                }
                spacing: 3

                Text {
                    width: parent.width
                    text: questRow.step ? questRow.step.title : "All steps done"
                    textFormat: Text.PlainText
                    color: !questRow.step ? rootPlacesTop.pt.successColor : questRow.step.status === "blocked" ? rootPlacesTop.pt.warningColor : rootPlacesTop.pt.primaryTextColor
                    font.pixelSize: rootPlacesTop.pt.questPixelSize
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    text: questRow.quest?.title ?? ""
                    textFormat: Text.PlainText
                    color: rootPlacesTop.pt.secondaryTextColor
                    font.pixelSize: rootPlacesTop.pt.captionPixelSize
                    elide: Text.ElideRight
                }
            }

            MouseArea {
                id: questMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: rootPlacesTop.questChosen()
            }
        }
    }

    // A number that does not apply (no remote, no QuestLog) is left out, not shown as 0.
    function projectFacts() {
        const list = [];
        const waiting = questCard ? questCard.waiting : 0;

        if (hasGit && summary.tracked)
            list.push({ value: summary.ahead, label: "to push", tone: summary.ahead > 0 ? pt.primaryTextColor : pt.secondaryTextColor });
        if (hasGit && summary.behind > 0)
            list.push({ value: summary.behind, label: "to pull", tone: pt.warningColor });
        if (questCard)
            list.push({ value: waiting, label: "waiting", tone: waiting > 0 ? pt.warningColor : pt.secondaryTextColor });

        const last = hasGit ? numbers.since(summary.lastCommitTime, Date.now()) : null;

        if (last)
            list.push({ value: last.value + " " + last.unit, label: "since the last commit", tone: pt.primaryTextColor });
        return list;
    }

    // What its blocks are up to right now.
    function placeFacts() {
        const list = [];
        const some = count => count > 0 ? pt.primaryTextColor : pt.secondaryTextColor;

        for (const block of project.blocks) {
            const items = service.blockItems(block);

            if (block.type === "calendar") {
                // All of them, not only the ones the block has room for.
                const events = service.upcomingEvents(block.days, Infinity);
                const today = events.filter(event => event.day === "Today").length;

                list.push({ value: today, label: today === 1 ? "event left today" : "events left today", tone: some(today) });
                // The next one with a time: "all day" is no news.
                const next = events.find(event => !event.allDay);

                if (next)
                    list.push({ value: next.time, label: (next.day === "Today" ? "" : next.day + "  ·  ") + next.title, tone: pt.primaryTextColor });
            } else if (block.type === "todos") {
                const open = service.todos.filter(todo => block.states.indexOf(todo.state) >= 0).length;

                list.push({ value: open, label: open === 1 ? "open todo" : "open todos", tone: some(open) });
            } else if (block.type === "ssh" && items.length > 0) {
                const checked = items.filter(item => service.sshReachable[item.host]).length > 0;
                const up = items.filter(item => service.sshReachable[item.host] === "up").length;

                list.push({ value: checked ? up + " of " + items.length : items.length, label: checked ? "servers up" : "servers", tone: pt.primaryTextColor });
            } else if (block.type === "smb" && items.length > 0) {
                const mounted = items.filter(item => item.mounted).length;

                list.push({ value: mounted + " of " + items.length, label: "shares mounted", tone: some(mounted) });
            } else if (block.type === "usb" && items.length > 0) {
                list.push({ value: items.length, label: items.length === 1 ? "USB drive" : "USB drives", tone: pt.primaryTextColor });
            }
        }
        return list;
    }
}
