import QtQuick

// One quiet card around a block that belongs together. Children go into a padded
// column; HabloCardRow is the two-card version with a scene.
Rectangle {
    id: rootHabloCard

    required property QtObject st

    default property alias content: cardColumn.data

    height: cardColumn.implicitHeight + st.cardPadding * 2
    radius: st.cardRadius
    color: st.cardColor
    border.width: 1
    border.color: st.cardBorderColor

    Column {
        id: cardColumn

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: rootHabloCard.st.cardPadding
        anchors.rightMargin: rootHabloCard.st.cardPadding
        spacing: rootHabloCard.st.sectionSpacing
    }
}
