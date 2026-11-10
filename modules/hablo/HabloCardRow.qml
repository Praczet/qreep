import QtQuick

// The word and its clues on one card, the scene on another, side by side. Shared by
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

    height: Math.max(textColumn.implicitHeight, sceneHost.height) + st.cardPadding * 2

    Rectangle {
        id: textCard

        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: (parent.width - rootHabloCardRow.st.sectionSpacing) / 2
        radius: rootHabloCardRow.st.cardRadius
        color: rootHabloCardRow.st.cardColor
        border.width: 1
        border.color: rootHabloCardRow.st.cardBorderColor
    }

    Rectangle {
        id: sceneCard

        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        // Same width as the word card: uneven halves look like a mistake.
        width: textCard.width
        radius: rootHabloCardRow.st.cardRadius
        color: rootHabloCardRow.st.cardColor
        border.width: 1
        border.color: rootHabloCardRow.st.cardBorderColor
    }

    Column {
        id: textColumn

        anchors.left: textCard.left
        anchors.leftMargin: rootHabloCardRow.st.cardPadding
        anchors.verticalCenter: parent.verticalCenter
        width: textCard.width - rootHabloCardRow.st.cardPadding * 2
        spacing: rootHabloCardRow.st.sectionSpacing
    }

    HabloSceneHost {
        id: sceneHost

        anchors.centerIn: sceneCard
        st: rootHabloCardRow.st
        scene: rootHabloCardRow.scene
        stage: rootHabloCardRow.stage
        total: rootHabloCardRow.total
        lost: rootHabloCardRow.lost
        won: rootHabloCardRow.won
    }
}
