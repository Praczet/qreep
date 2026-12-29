import QtQuick

// One entry in the list: its icon, its name, and faintly where it is kept.
Item {
    id: rootFastPasswordRow

    required property QtObject ft
    required property string iconFontFamily
    required property var entry
    property bool selected: false

    signal clicked

    width: ListView.view ? ListView.view.width : 320
    height: ft.rowHeight

    Text {
        id: icon

        anchors.verticalCenter: parent.verticalCenter
        x: 14
        width: 28
        horizontalAlignment: Text.AlignHCenter
        text: rootFastPasswordRow.entry.icon
        color: rootFastPasswordRow.selected ? rootFastPasswordRow.ft.accentColor : rootFastPasswordRow.ft.dimColor
        font.family: rootFastPasswordRow.iconFontFamily
        font.pixelSize: rootFastPasswordRow.ft.iconPixelSize

        Behavior on color {
            ColorAnimation {
                duration: 160
            }
        }
    }

    Text {
        id: name

        anchors.verticalCenter: parent.verticalCenter
        anchors.left: icon.right
        anchors.leftMargin: 14
        width: Math.min(implicitWidth, parent.width * 0.55)
        text: rootFastPasswordRow.entry.label
        textFormat: Text.PlainText
        color: rowMouse.containsMouse || rootFastPasswordRow.selected ? rootFastPasswordRow.ft.textColor : rootFastPasswordRow.ft.dimColor
        font.pixelSize: rootFastPasswordRow.ft.bodyPixelSize
        font.weight: rootFastPasswordRow.selected ? Font.DemiBold : Font.Normal
        elide: Text.ElideRight
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: name.right
        anchors.leftMargin: 20
        anchors.right: parent.right
        anchors.rightMargin: 16
        horizontalAlignment: Text.AlignRight
        text: rootFastPasswordRow.entry.group
        textFormat: Text.PlainText
        color: rootFastPasswordRow.ft.faintColor
        font.pixelSize: rootFastPasswordRow.ft.smallPixelSize
        elide: Text.ElideRight
    }

    MouseArea {
        id: rowMouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: rootFastPasswordRow.clicked()
    }
}
