import QtQuick

// One project in the left list: icon, name, and a dot when something in it waits
// for you. Draws its own group header when it is the first of its group.
Item {
    id: rootPlacesProjectRow

    required property QtObject theme
    required property QtObject service
    required property var project
    required property bool selected
    required property bool firstOfGroup
    property bool waiting: false
    property bool showKey: false

    readonly property QtObject pt: theme.modules.places
    readonly property var summary: service.summaries[project.id] || null

    signal clicked
    signal doubleClicked

    height: (firstOfGroup ? groupHeader.height : 0) + row.height

    Text {
        id: groupHeader

        visible: rootPlacesProjectRow.firstOfGroup
        width: parent.width
        height: 30
        leftPadding: 8
        verticalAlignment: Text.AlignBottom
        bottomPadding: 6
        text: rootPlacesProjectRow.project.group
        color: rootPlacesProjectRow.pt.sectionColor
        font.pixelSize: rootPlacesProjectRow.pt.sectionPixelSize
        font.bold: true
        font.capitalization: Font.AllUppercase
        font.letterSpacing: 1
    }

    Rectangle {
        id: row

        y: rootPlacesProjectRow.firstOfGroup ? groupHeader.height : 0
        width: parent.width
        height: rootPlacesProjectRow.pt.rowHeight
        radius: rootPlacesProjectRow.pt.rowRadius
        color: rootPlacesProjectRow.selected ? rootPlacesProjectRow.pt.selectedRowColor : (mouse.containsMouse ? rootPlacesProjectRow.pt.hoveredRowColor : "transparent")
        border.width: rootPlacesProjectRow.selected ? 1 : 0
        border.color: rootPlacesProjectRow.pt.selectedBorderColor

        Behavior on color {
            ColorAnimation {
                duration: 90
            }
        }

        PlacesIcon {
            id: icon

            anchors {
                left: parent.left
                leftMargin: 12
                verticalCenter: parent.verticalCenter
            }
            width: rootPlacesProjectRow.pt.listIconSize
            height: width
            source: rootPlacesProjectRow.service.iconSource(rootPlacesProjectRow.project)
            glyph: rootPlacesProjectRow.project.icon
            tint: rootPlacesProjectRow.project.tint !== false
            name: rootPlacesProjectRow.project.name
            color: rootPlacesProjectRow.selected ? rootPlacesProjectRow.pt.accentColor : rootPlacesProjectRow.pt.primaryTextColor
            fontFamily: rootPlacesProjectRow.theme.iconFontFamily
        }

        Text {
            anchors {
                left: icon.right
                leftMargin: 14
                right: dot.left
                rightMargin: 8
                verticalCenter: parent.verticalCenter
            }
            text: rootPlacesProjectRow.project.name
            color: rootPlacesProjectRow.summary && rootPlacesProjectRow.summary.missing ? rootPlacesProjectRow.pt.errorColor : rootPlacesProjectRow.pt.primaryTextColor
            font.pixelSize: rootPlacesProjectRow.pt.bodyPixelSize + 1
            font.bold: rootPlacesProjectRow.selected
            elide: Text.ElideRight
        }

        Rectangle {
            id: dot

            anchors {
                right: parent.right
                rightMargin: 16
                verticalCenter: parent.verticalCenter
            }
            width: 8
            height: 8
            radius: 4
            visible: rootPlacesProjectRow.waiting && !key.visible
            color: rootPlacesProjectRow.pt.warningColor
        }

        PlacesKeyCap {
            id: key

            anchors {
                right: parent.right
                rightMargin: 12
                verticalCenter: parent.verticalCenter
            }
            pt: rootPlacesProjectRow.pt
            text: rootPlacesProjectRow.service.entryKey(rootPlacesProjectRow.project.id)
            shown: rootPlacesProjectRow.showKey
        }

        MouseArea {
            id: mouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: rootPlacesProjectRow.clicked()
            onDoubleClicked: rootPlacesProjectRow.doubleClicked()
        }
    }
}
