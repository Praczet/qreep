import QtQuick

// Main action button (editor, cockpit, folder, terminal, ...).
Rectangle {
    id: rootPlacesActionButton

    required property QtObject pt
    property string icon: ""
    property string label: ""
    property string hint: ""
    property bool selected: false
    property string iconFontFamily: ""
    // The shortcut floats over the corner, only when asked for.
    property bool showHint: false

    signal clicked

    implicitWidth: row.implicitWidth + 2 * pt.actionPadding
    implicitHeight: pt.actionHeight
    radius: pt.actionRadius
    color: selected ? pt.selectedRowColor : (mouse.containsMouse ? pt.hoveredRowColor : pt.chipColor)
    border.width: 1
    border.color: selected ? pt.selectedBorderColor : (mouse.containsMouse ? pt.withAlpha(pt.selectedBorderColor, 0.45) : "transparent")

    Behavior on color {
        ColorAnimation {
            duration: 90
        }
    }

    Row {
        id: row

        anchors.centerIn: parent
        spacing: 10

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: rootPlacesActionButton.icon
            color: rootPlacesActionButton.selected ? rootPlacesActionButton.pt.accentColor : rootPlacesActionButton.pt.primaryTextColor
            font.family: rootPlacesActionButton.iconFontFamily
            font.pixelSize: rootPlacesActionButton.pt.actionIconPixelSize
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: rootPlacesActionButton.label
            color: rootPlacesActionButton.selected ? rootPlacesActionButton.pt.accentColor : rootPlacesActionButton.pt.primaryTextColor
            font.pixelSize: rootPlacesActionButton.pt.actionPixelSize
            font.bold: rootPlacesActionButton.selected
        }
    }

    PlacesKeyCap {
        anchors.horizontalCenter: parent.right
        anchors.horizontalCenterOffset: -14
        anchors.verticalCenter: parent.top
        pt: rootPlacesActionButton.pt
        text: rootPlacesActionButton.hint
        shown: rootPlacesActionButton.showHint
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: rootPlacesActionButton.clicked()
    }
}
