import QtQuick

// /icon results. The previews sit on a mid-tone tile because symbolic icons
// come in near-black and near-white, and each vanishes on one of the extremes.
GridView {
    id: rootKipIconGrid

    required property QtObject kipTheme
    required property QtObject icons
    required property int columns
    property int selectedIndex: 0
    property real maxHeight: 400

    signal activated(int index)

    height: Math.min(Math.ceil(icons.icons.length / columns) * cellHeight, maxHeight)
    model: icons.icons
    cellWidth: width / columns
    cellHeight: kipTheme.iconCellHeight
    currentIndex: selectedIndex
    interactive: contentHeight > height
    boundsBehavior: Flickable.StopAtBounds
    clip: true

    onCurrentIndexChanged: {
        if (currentIndex >= 0)
            positionViewAtIndex(currentIndex, GridView.Contain);
    }

    delegate: Item {
        id: iconCell

        required property var modelData
        required property int index

        readonly property bool selected: index === rootKipIconGrid.selectedIndex

        width: GridView.view.cellWidth
        height: GridView.view.cellHeight

        Rectangle {
            anchors.fill: parent
            anchors.margins: 3
            radius: rootKipIconGrid.kipTheme.rowRadius
            color: iconCell.selected ? rootKipIconGrid.kipTheme.selectedRowColor : (iconMouse.containsMouse ? rootKipIconGrid.kipTheme.iconHoverColor : "transparent")
            border.width: iconCell.selected ? 1 : 0
            border.color: rootKipIconGrid.kipTheme.focusBorderColor

            Rectangle {
                id: tile

                anchors.top: parent.top
                anchors.topMargin: 6
                anchors.horizontalCenter: parent.horizontalCenter
                width: rootKipIconGrid.kipTheme.iconTileSize
                height: width
                radius: rootKipIconGrid.kipTheme.rowRadius
                color: rootKipIconGrid.kipTheme.iconTileColor

                Image {
                    anchors.centerIn: parent
                    width: rootKipIconGrid.kipTheme.iconPreviewSize
                    height: width
                    source: "file://" + iconCell.modelData.path.split("/").map(encodeURIComponent).join("/")
                    sourceSize.width: rootKipIconGrid.kipTheme.iconPreviewSize * 2
                    sourceSize.height: rootKipIconGrid.kipTheme.iconPreviewSize * 2
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    cache: false
                }
            }

            Column {
                anchors {
                    left: parent.left
                    right: parent.right
                    top: tile.bottom
                    topMargin: 3
                    leftMargin: 4
                    rightMargin: 4
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: iconCell.modelData.name
                    color: rootKipIconGrid.kipTheme.fileColor
                    font.pixelSize: rootKipIconGrid.kipTheme.metaPixelSize
                    elide: Text.ElideMiddle
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: iconCell.modelData.theme
                    color: iconCell.modelData.current ? rootKipIconGrid.kipTheme.focusBorderColor : rootKipIconGrid.kipTheme.secondaryTextColor
                    font.pixelSize: rootKipIconGrid.kipTheme.metaPixelSize
                    elide: Text.ElideRight
                }
            }
        }

        MouseArea {
            id: iconMouse

            anchors.fill: parent
            hoverEnabled: true
            onClicked: rootKipIconGrid.activated(iconCell.index)
        }
    }
}
