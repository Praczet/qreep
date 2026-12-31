import QtQuick

// One list instead of five cards: the tabs choose what it shows. PlacesDetail owns the
// keyboard, the tabs' order and the rows.
Column {
    id: rootPlacesFiles

    required property QtObject pt
    required property QtObject detailPane
    property bool showKeys: false

    signal chosen(var item)

    readonly property var rows: detailPane.fileRows(detailPane.shownTab)

    spacing: 10

    Row {
        spacing: 28

        Repeater {
            model: rootPlacesFiles.detailPane.fileTabs

            Item {
                id: tab

                required property var modelData
                readonly property bool shown: modelData.id === rootPlacesFiles.detailPane.shownTab
                readonly property int count: rootPlacesFiles.detailPane.fileRows(modelData.id).length

                width: label.implicitWidth
                height: rootPlacesFiles.pt.tabHeight
                opacity: count > 0 ? 1 : 0.4

                Text {
                    id: label

                    anchors.verticalCenter: parent.verticalCenter
                    text: tab.modelData.label
                    color: tab.shown ? rootPlacesFiles.pt.primaryTextColor : tabMouse.containsMouse ? rootPlacesFiles.pt.accentColor : rootPlacesFiles.pt.secondaryTextColor
                    font.pixelSize: rootPlacesFiles.pt.tabPixelSize
                    font.weight: tab.shown ? Font.DemiBold : Font.Normal
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 2
                    radius: 1
                    visible: tab.shown
                    color: rootPlacesFiles.pt.accentColor
                }

                PlacesKeyCap {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.top
                    pt: rootPlacesFiles.pt
                    shown: rootPlacesFiles.showKeys
                    text: rootPlacesFiles.detailPane.shortcutFor(tab.modelData.id)
                }

                MouseArea {
                    id: tabMouse

                    anchors.fill: parent
                    enabled: tab.count > 0
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: rootPlacesFiles.detailPane.focusCard(tab.modelData.id)
                }
            }
        }

        // The one key for the whole row; the caps above are for one tab each.
        PlacesKeyCap {
            anchors.verticalCenter: parent.verticalCenter
            pt: rootPlacesFiles.pt
            shown: rootPlacesFiles.showKeys
            text: "Alt+F"
        }
    }

    Column {
        width: parent.width

        Repeater {
            model: rootPlacesFiles.rows.slice(0, rootPlacesFiles.detailPane.listRows)

            Rectangle {
                id: row

                required property var modelData
                required property int index
                readonly property bool selected: rootPlacesFiles.detailPane.isFileSelected(rootPlacesFiles.detailPane.shownTab, index)

                width: rootPlacesFiles.width
                height: rootPlacesFiles.pt.pageRowHeight
                radius: rootPlacesFiles.pt.rowRadius
                color: selected ? rootPlacesFiles.pt.selectedRowColor : rowMouse.containsMouse ? rootPlacesFiles.pt.hoveredRowColor : "transparent"
                onSelectedChanged: {
                    if (selected)
                        rootPlacesFiles.detailPane.ensureVisible(this);
                }

                Text {
                    id: name

                    anchors {
                        left: parent.left
                        leftMargin: 10
                        verticalCenter: parent.verticalCenter
                    }
                    width: Math.min(implicitWidth, row.width - 160)
                    text: row.modelData.name
                    textFormat: Text.PlainText
                    color: row.modelData.tone
                    font.pixelSize: rootPlacesFiles.pt.rowPixelSize
                    elide: Text.ElideRight
                }

                Text {
                    anchors {
                        left: name.right
                        leftMargin: 12
                        right: age.left
                        rightMargin: 12
                        baseline: name.baseline
                    }
                    text: row.modelData.folder
                    textFormat: Text.PlainText
                    color: rootPlacesFiles.pt.secondaryTextColor
                    opacity: 0.7
                    font.pixelSize: rootPlacesFiles.pt.quietPixelSize
                    elide: Text.ElideMiddle
                }

                Text {
                    id: age

                    anchors {
                        right: parent.right
                        rightMargin: 10
                        baseline: name.baseline
                    }
                    text: row.modelData.note
                    color: rootPlacesFiles.pt.secondaryTextColor
                    font.pixelSize: rootPlacesFiles.pt.quietPixelSize
                }

                MouseArea {
                    id: rowMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: rootPlacesFiles.chosen(row.modelData.item)
                }
            }
        }
    }
}
