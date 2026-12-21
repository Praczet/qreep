import QtQuick
import QtQuick.Shapes

// One project in the journal. Narrow: how far it is. Wide: one quest, and its next step.
Rectangle {
    id: rootQuestLogCard

    required property QtObject qt
    required property QtObject numbers
    required property QtObject wording
    required property var card
    property bool wide: false
    property int questIndex: 0

    readonly property var quest: card.quests[Math.min(questIndex, card.quests.length - 1)]
    readonly property bool waits: numbers.waits(quest)
    readonly property var step: quest.now ?? quest.next

    signal chosen
    signal opened
    signal turned(int step)

    width: wide ? qt.wideCard : qt.narrowCard
    radius: qt.radius
    color: wide ? qt.wideCardColor : qt.cardColor
    border.width: 1
    border.color: wide ? Qt.alpha(waits ? qt.waitingColor : qt.accentColor, 0.5) : qt.borderColor
    clip: true

    Behavior on width {
        NumberAnimation {
            duration: rootQuestLogCard.qt.animationDuration
            easing.type: Easing.OutCubic
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: rootQuestLogCard.wide ? rootQuestLogCard.opened() : rootQuestLogCard.chosen()
        onWheel: wheel => {
            if (rootQuestLogCard.wide && wheel.angleDelta.y !== 0)
                rootQuestLogCard.turned(wheel.angleDelta.y < 0 ? 1 : -1);
        }
    }

    // Narrow.
    Column {
        anchors.centerIn: parent
        width: rootQuestLogCard.qt.narrowCard - rootQuestLogCard.qt.padding
        spacing: 26
        opacity: rootQuestLogCard.wide ? 0 : 1
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation {
                duration: rootQuestLogCard.qt.animationDuration / 2
            }
        }

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 180
            height: width

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeColor: rootQuestLogCard.qt.trackColor
                    strokeWidth: 10
                    fillColor: "transparent"

                    PathAngleArc {
                        centerX: 90
                        centerY: 90
                        radiusX: 82
                        radiusY: 82
                        sweepAngle: 360
                    }
                }

                ShapePath {
                    strokeColor: rootQuestLogCard.qt.accentColor
                    strokeWidth: 10
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap

                    PathAngleArc {
                        centerX: 90
                        centerY: 90
                        radiusX: 82
                        radiusY: 82
                        startAngle: -90
                        sweepAngle: 360 * rootQuestLogCard.card.share
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                text: Math.floor(rootQuestLogCard.card.share * 100) + "%"
                color: rootQuestLogCard.qt.textColor
                font.pixelSize: 38
                font.weight: Font.Light
            }
        }

        Text {
            width: parent.width
            text: rootQuestLogCard.card.name
            textFormat: Text.PlainText
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            color: rootQuestLogCard.qt.textColor
            font.pixelSize: rootQuestLogCard.qt.projectPixelSize
            font.weight: Font.DemiBold
        }

        Text {
            width: parent.width
            text: rootQuestLogCard.card.waiting > 0 ? rootQuestLogCard.card.waiting + " waiting" : rootQuestLogCard.card.quests.length + (rootQuestLogCard.card.quests.length === 1 ? " quest" : " quests")
            horizontalAlignment: Text.AlignHCenter
            color: rootQuestLogCard.card.waiting > 0 ? rootQuestLogCard.qt.waitingColor : rootQuestLogCard.qt.dimColor
            font.pixelSize: rootQuestLogCard.qt.captionPixelSize
        }
    }

    // Wide.
    Item {
        anchors {
            top: parent.top
            bottom: parent.bottom
            left: parent.left
            margins: rootQuestLogCard.qt.padding
        }
        width: rootQuestLogCard.qt.wideCard - rootQuestLogCard.qt.padding * 2
        opacity: rootQuestLogCard.wide ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation {
                duration: rootQuestLogCard.qt.animationDuration
            }
        }

        Text {
            id: project

            text: rootQuestLogCard.card.name
            textFormat: Text.PlainText
            color: rootQuestLogCard.qt.accentColor
            font.pixelSize: rootQuestLogCard.qt.projectPixelSize
            font.weight: Font.DemiBold
        }

        Text {
            anchors.right: parent.right
            anchors.baseline: project.baseline
            visible: rootQuestLogCard.card.quests.length > 1
            text: "quest " + (rootQuestLogCard.questIndex + 1) + " of " + rootQuestLogCard.card.quests.length + "   ↑↓"
            color: rootQuestLogCard.qt.dimColor
            font.pixelSize: rootQuestLogCard.qt.captionPixelSize
        }

        Text {
            id: title

            anchors {
                top: project.bottom
                topMargin: 18
            }
            width: parent.width
            text: rootQuestLogCard.quest.title
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            color: rootQuestLogCard.qt.textColor
            font.pixelSize: rootQuestLogCard.qt.questPixelSize
            font.weight: Font.Bold
        }

        Loader {
            anchors {
                left: parent.left
                right: parent.right
                top: title.bottom
                bottom: now.top
                topMargin: 14
                bottomMargin: 14
            }
            active: rootQuestLogCard.wide

            sourceComponent: QuestLogTrail {
                qt: rootQuestLogCard.qt
                numbers: rootQuestLogCard.numbers
                quest: rootQuestLogCard.quest
            }
        }

        Column {
            id: now

            anchors.bottom: footer.top
            anchors.bottomMargin: 26
            width: parent.width
            spacing: 8

            Text {
                text: rootQuestLogCard.waits ? "WAITING" : rootQuestLogCard.quest.now ? "NOW" : rootQuestLogCard.step ? "UP NEXT" : "ALL STEPS DONE"
                color: rootQuestLogCard.waits ? rootQuestLogCard.qt.waitingColor : rootQuestLogCard.qt.accentColor
                font.pixelSize: 13
                font.weight: Font.Bold
                font.letterSpacing: 2
            }

            Text {
                width: parent.width
                visible: text.length > 0
                text: rootQuestLogCard.step?.title ?? ""
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: rootQuestLogCard.qt.textColor
                font.pixelSize: rootQuestLogCard.qt.stepPixelSize
                font.weight: Font.DemiBold
            }

            Text {
                width: Math.min(parent.width, 900)
                visible: text.length > 0
                text: rootQuestLogCard.step?.summary ?? ""
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                lineHeight: 1.2
                color: rootQuestLogCard.qt.dimColor
                font.pixelSize: rootQuestLogCard.qt.bodyPixelSize
            }
        }

        Text {
            id: footer

            anchors.bottom: parent.bottom
            text: rootQuestLogCard.quest.completed + " of " + rootQuestLogCard.quest.steps.length + " steps  ·  " + rootQuestLogCard.wording.ago((Date.now() - Date.parse(rootQuestLogCard.quest.updatedAt)) / 1000)
            color: rootQuestLogCard.qt.dimColor
            font.pixelSize: rootQuestLogCard.qt.captionPixelSize
        }
    }
}
