import QtQuick

// The word and its clues on the left of one card, the scene and the lives on the right. Shared by
// hangman, puzzle and definition. Children go into the word card's column.
Item {
    id: rootHabloCardRow

    required property QtObject st
    required property string scene
    required property int stage
    required property int total
    required property bool lost
    required property bool won

    default property alias content: textColumn.data

    height: Math.max(textColumn.implicitHeight, sceneHost.height + lives.height) + st.cardPadding * 2

    Rectangle {
        anchors.fill: parent
        radius: rootHabloCardRow.st.cardRadius
        color: rootHabloCardRow.st.cardColor
        border.width: 1
        border.color: rootHabloCardRow.st.cardBorderColor
    }

    // The scene's half of the card, edge to edge, like looking out of a window.
    Rectangle {
        id: stageArea

        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: parent.width / 2
        radius: rootHabloCardRow.st.cardRadius
        color: rootHabloCardRow.st.stageColor
    }

    Column {
        id: textColumn

        anchors.left: parent.left
        anchors.leftMargin: rootHabloCardRow.st.cardPadding
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width / 2 - rootHabloCardRow.st.cardPadding * 2
        spacing: rootHabloCardRow.st.sectionSpacing
    }

    HabloSceneHost {
        id: sceneHost

        anchors.horizontalCenter: stageArea.horizontalCenter
        anchors.top: stageArea.top
        anchors.topMargin: rootHabloCardRow.st.cardPadding
        st: rootHabloCardRow.st
        scene: rootHabloCardRow.scene
        stage: rootHabloCardRow.stage
        total: rootHabloCardRow.total
        lost: rootHabloCardRow.lost
        won: rootHabloCardRow.won
    }

    // Lives as dots: each miss lets one go.
    Row {
        id: lives

        anchors.horizontalCenter: stageArea.horizontalCenter
        anchors.bottom: stageArea.bottom
        anchors.bottomMargin: rootHabloCardRow.st.cardPadding * 0.8
        height: rootHabloCardRow.st.lifeDotSize * 1.6
        spacing: rootHabloCardRow.st.lifeDotSize

        Repeater {
            model: rootHabloCardRow.total

            Rectangle {
                required property int index
                readonly property bool alive: index < rootHabloCardRow.total - rootHabloCardRow.stage

                anchors.verticalCenter: parent.verticalCenter
                width: rootHabloCardRow.st.lifeDotSize
                height: width
                radius: width / 2
                scale: alive ? 1 : 0.55
                color: alive ? rootHabloCardRow.st.accentColor : rootHabloCardRow.st.faintTextColor

                Behavior on scale {
                    NumberAnimation {
                        duration: 380
                        easing.type: Easing.InBack
                        easing.overshoot: 4
                    }
                }

                Behavior on color {
                    ColorAnimation {
                        duration: 380
                    }
                }
            }
        }
    }
}
