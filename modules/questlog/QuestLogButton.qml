import QtQuick
import "../../components" as Components

// The quest updated last, as a small wave. It opens up for a moment when a step is
// finished; the number is how many quests wait for someone.
Components.QreepModule {
    id: rootQuestLogButton

    required property QtObject controller

    readonly property QtObject qt: theme.modules.questlog
    readonly property var latest: controller.latest
    readonly property int waiting: controller.totals.waiting

    tooltipTitle: "Quests"

    readonly property Component tooltipBody: QuestLogTooltip {
        qt: rootQuestLogButton.qt
        controller: rootQuestLogButton.controller
    }

    Row {
        spacing: 10

        // The Places ID: the names there are whole sentences. The tooltip has those.
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: rootQuestLogButton.latest ? rootQuestLogButton.latest.project.toUpperCase() : ""
            textFormat: Text.PlainText
            color: rootQuestLogButton.qt.textColor
            font.pixelSize: rootQuestLogButton.qt.pillPixelSize
            font.weight: Font.DemiBold
        }

        Loader {
            anchors.verticalCenter: parent.verticalCenter
            active: rootQuestLogButton.latest !== null

            sourceComponent: QuestLogWave {
                qt: rootQuestLogButton.qt
                numbers: rootQuestLogButton.controller.numbers
                quest: rootQuestLogButton.latest.quest
                questKey: rootQuestLogButton.latest.key
            }
        }

        Item {
            anchors.verticalCenter: parent.verticalCenter
            visible: width > 0
            width: rootQuestLogButton.controller.news.length > 0 ? Math.min(news.implicitWidth, rootQuestLogButton.qt.newsWidth) : 0
            height: news.implicitHeight
            clip: true

            Behavior on width {
                NumberAnimation {
                    duration: rootQuestLogButton.qt.waveDuration
                    easing.type: Easing.InOutSine
                }
            }

            Text {
                id: news

                // Keeps the words while the pill closes over them.
                property string shown: ""

                width: Math.min(implicitWidth, rootQuestLogButton.qt.newsWidth)
                text: shown
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: rootQuestLogButton.qt.textColor
                font.pixelSize: rootQuestLogButton.qt.pillPixelSize

                Connections {
                    target: rootQuestLogButton.controller

                    function onNewsChanged() {
                        if (rootQuestLogButton.controller.news.length > 0)
                            news.shown = rootQuestLogButton.controller.news;
                    }
                }
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: rootQuestLogButton.waiting > 0
            text: rootQuestLogButton.waiting
            color: rootQuestLogButton.qt.dimColor
            font.pixelSize: rootQuestLogButton.qt.pillPixelSize
        }
    }
}
