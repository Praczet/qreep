import QtQuick

// What the pill's tooltip shows: a row per project, each with its own wave.
Column {
    id: rootQuestLogTooltip

    required property QtObject qt
    required property QtObject controller

    readonly property QtObject numbers: controller.numbers
    readonly property var cards: numbers.cards(controller.logs)

    topPadding: 4
    bottomPadding: 4
    spacing: 14

    Repeater {
        model: rootQuestLogTooltip.cards

        Row {
            id: row

            required property var modelData

            readonly property var quest: rootQuestLogTooltip.numbers.newest(modelData)
            readonly property int current: rootQuestLogTooltip.numbers.currentStep(quest)
            readonly property var step: current < 0 ? null : quest.steps[current]

            spacing: 16

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: rootQuestLogTooltip.qt.tooltipNameWidth

                Text {
                    text: row.modelData.id.toUpperCase()
                    textFormat: Text.PlainText
                    width: parent.width
                    elide: Text.ElideRight
                    color: rootQuestLogTooltip.qt.textColor
                    font.pixelSize: rootQuestLogTooltip.qt.pillPixelSize
                    font.weight: Font.DemiBold
                }

                Text {
                    text: row.quest.completed + " of " + row.quest.steps.length
                    color: rootQuestLogTooltip.qt.dimColor
                    font.pixelSize: rootQuestLogTooltip.qt.tooltipPixelSize
                }
            }

            QuestLogWave {
                anchors.verticalCenter: parent.verticalCenter
                qt: rootQuestLogTooltip.qt
                numbers: rootQuestLogTooltip.numbers
                quest: row.quest
                questKey: row.modelData.id + "/" + row.quest.id
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: rootQuestLogTooltip.qt.tooltipTextWidth

                Text {
                    width: parent.width
                    text: row.step ? row.step.title : "All steps done"
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: !row.step ? rootQuestLogTooltip.qt.doneColor : row.step.status === "blocked" ? rootQuestLogTooltip.qt.waitingColor : rootQuestLogTooltip.qt.textColor
                    font.pixelSize: rootQuestLogTooltip.qt.pillPixelSize
                }

                Text {
                    width: parent.width
                    text: row.quest.title
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: rootQuestLogTooltip.qt.dimColor
                    font.pixelSize: rootQuestLogTooltip.qt.tooltipPixelSize
                }
            }
        }
    }

    Rectangle {
        width: parent.width
        height: 1
        color: rootQuestLogTooltip.qt.trackColor
    }

    Row {
        spacing: 22

        Repeater {
            model: [
                { value: rootQuestLogTooltip.controller.totals.waiting, label: "waiting", tone: rootQuestLogTooltip.qt.waitingColor },
                { value: rootQuestLogTooltip.controller.totals.active, label: "active", tone: rootQuestLogTooltip.qt.accentColor },
                { value: rootQuestLogTooltip.controller.totals.finished, label: "finished in 7 days", tone: rootQuestLogTooltip.qt.doneColor }
            ]

            Row {
                id: total

                required property var modelData

                spacing: 6

                Text {
                    id: value

                    text: total.modelData.value
                    color: total.modelData.tone
                    font.pixelSize: rootQuestLogTooltip.qt.pillPixelSize
                    font.weight: Font.DemiBold
                }

                Text {
                    anchors.baseline: value.baseline
                    text: total.modelData.label
                    color: rootQuestLogTooltip.qt.dimColor
                    font.pixelSize: rootQuestLogTooltip.qt.tooltipPixelSize
                }
            }
        }
    }

    Text {
        visible: text.length > 0
        width: parent.width
        text: rootQuestLogTooltip.controller.problems.join("\n")
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        color: rootQuestLogTooltip.qt.waitingColor
        font.pixelSize: rootQuestLogTooltip.qt.tooltipPixelSize
    }

    Text {
        text: "Click: open the latest quest"
        color: rootQuestLogTooltip.qt.faintColor
        font.pixelSize: rootQuestLogTooltip.qt.tooltipPixelSize
    }
}
