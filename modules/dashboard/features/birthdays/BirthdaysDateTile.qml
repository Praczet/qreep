import QtQuick

// A little desk calendar page for the birthdays card: month band on top, the day below.
Rectangle {
    id: rootBirthdaysDateTile

    required property QtObject theme
    required property date day
    property bool highlight: false
    property real size: 44

    width: size
    height: size * 1.1
    radius: size * 0.18
    color: rootBirthdaysDateTile.theme.surfaceContainerHigh
    border.width: 1
    border.color: highlight ? rootBirthdaysDateTile.theme.modules.dashboard.accentColor : rootBirthdaysDateTile.theme.modules.dashboard.borderColor
    clip: true

    Rectangle {
        width: parent.width
        height: parent.height * 0.3
        color: rootBirthdaysDateTile.highlight ? rootBirthdaysDateTile.theme.modules.dashboard.accentColor : rootBirthdaysDateTile.theme.primaryContainer

        Text {
            anchors.centerIn: parent
            text: Qt.formatDate(rootBirthdaysDateTile.day, "MMM").toUpperCase()
            color: rootBirthdaysDateTile.highlight ? rootBirthdaysDateTile.theme.on_primary : rootBirthdaysDateTile.theme.on_primary_container
            font.pixelSize: Math.max(9, rootBirthdaysDateTile.size * 0.17)
            font.bold: true
            font.letterSpacing: 1
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: parent.height * 0.15
        text: Qt.formatDate(rootBirthdaysDateTile.day, "d")
        color: rootBirthdaysDateTile.theme.modules.dashboard.primaryTextColor
        font.pixelSize: rootBirthdaysDateTile.size * 0.42
    }
}
