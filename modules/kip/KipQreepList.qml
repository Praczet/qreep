import QtQuick

// /qreep rows: icon, human label, and the raw "target function <args>" dim on
// the right so the actual call is never a mystery. Grouped by catalog group;
// the service sorts so each group is contiguous.
//
// Group headers are drawn by the row itself (first row of a group), not by
// ListView sections: those kept the previous list's first header when the
// JS array model was replaced, so "Bar: overlay" sat under SURFACES.
ListView {
    id: rootKipQreepList

    required property QtObject kipTheme
    required property string iconFontFamily
    required property var results
    // Group title -> icon, from the catalog, for section headers.
    property var groupIcons: ({})

    signal activated(int index)

    model: results
    clip: true
    spacing: 2
    boundsBehavior: Flickable.StopAtBounds
    interactive: contentHeight > height
    implicitHeight: contentHeight
    // The selection glides from row to row instead of jumping, over group headers too.
    highlightFollowsCurrentItem: false
    highlight: KipGlider {
        kipTheme: rootKipQreepList.kipTheme
        target: rootKipQreepList.currentItem
    }

    onCurrentIndexChanged: {
        if (currentIndex >= 0)
            positionViewAtIndex(currentIndex, ListView.Contain);
    }

    delegate: Item {
        id: qreepDelegate

        required property var modelData
        required property int index

        readonly property bool firstOfGroup: index === 0 || rootKipQreepList.results[index - 1].groupTitle !== modelData.groupTitle

        // Where on this delegate the selection plate sits: the row, not its header.
        readonly property real plateY: qreepRow.y
        readonly property real plateHeight: qreepRow.height

        width: ListView.view.width
        height: (firstOfGroup ? sectionHeader.height : 0) + qreepRow.height

        Item {
            id: sectionHeader

            visible: qreepDelegate.firstOfGroup
            width: parent.width
            height: rootKipQreepList.kipTheme.qreepSectionHeight

            Row {
                anchors {
                    left: parent.left
                    leftMargin: 6
                    bottom: parent.bottom
                    bottomMargin: 6
                }
                spacing: 8

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: rootKipQreepList.groupIcons[qreepDelegate.modelData.groupTitle] || ""
                    color: rootKipQreepList.kipTheme.tertiaryAccentColor
                    font.family: rootKipQreepList.iconFontFamily
                    font.pixelSize: rootKipQreepList.kipTheme.qreepSectionIconPixelSize
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qreepDelegate.modelData.groupTitle
                    color: rootKipQreepList.kipTheme.tertiaryAccentColor
                    font.pixelSize: rootKipQreepList.kipTheme.qreepSectionPixelSize
                    font.bold: true
                    font.capitalization: Font.AllUppercase
                    font.letterSpacing: 1
                }
            }
        }

        Rectangle {
            id: qreepRow

            readonly property var modelData: qreepDelegate.modelData
            readonly property int index: qreepDelegate.index
            readonly property bool selected: index === rootKipQreepList.currentIndex

            y: qreepDelegate.firstOfGroup ? sectionHeader.height : 0
            width: parent.width
            height: rootKipQreepList.kipTheme.qreepRowHeight
            radius: rootKipQreepList.kipTheme.rowRadius
            // The selected row is drawn by the gliding plate under it.
            color: !selected && rowMouse.containsMouse ? rootKipQreepList.kipTheme.hoveredRowColor : "transparent"
            // Debug/hidden rows only show with Ctrl+H; dim them so they look borrowed.
            opacity: qreepRow.modelData.listed ? 1 : 0.62

            Behavior on color {
                ColorAnimation {
                    duration: rootKipQreepList.kipTheme.reducedMotion ? 0 : 90
                }
            }

            Rectangle {
                id: iconBox

                anchors {
                    left: parent.left
                    leftMargin: 8
                    verticalCenter: parent.verticalCenter
                }
                width: rootKipQreepList.kipTheme.qreepIconBoxSize
                height: width
                radius: rootKipQreepList.kipTheme.chipRadius
                color: qreepRow.selected ? rootKipQreepList.kipTheme.accentColor : rootKipQreepList.kipTheme.chipColor
                // Fades and grows in step with the gliding plate, not on the spot.
                scale: qreepRow.selected ? rootKipQreepList.kipTheme.listSelectedIconScale : 1

                Behavior on color {
                    ColorAnimation {
                        duration: rootKipQreepList.kipTheme.reducedMotion ? 0 : rootKipQreepList.kipTheme.appMoveDuration
                        easing.type: Easing.OutCubic
                    }
                }

                Behavior on scale {
                    NumberAnimation {
                        duration: rootKipQreepList.kipTheme.reducedMotion ? 0 : rootKipQreepList.kipTheme.appMoveDuration
                        easing.type: Easing.OutBack
                        easing.overshoot: 2
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: qreepRow.modelData.icon
                    color: qreepRow.selected ? rootKipQreepList.kipTheme.chooserColor : rootKipQreepList.kipTheme.accentColor
                    font.family: rootKipQreepList.iconFontFamily
                    font.pixelSize: rootKipQreepList.kipTheme.qreepIconPixelSize

                    Behavior on color {
                        ColorAnimation {
                            duration: rootKipQreepList.kipTheme.reducedMotion ? 0 : rootKipQreepList.kipTheme.appMoveDuration
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            }

            Text {
                id: titleText

                anchors {
                    left: iconBox.right
                    // Bold cannot animate; a small step to the right can.
                    leftMargin: qreepRow.selected ? 10 + rootKipQreepList.kipTheme.listSelectedShift : 10
                    verticalCenter: parent.verticalCenter
                }
                width: Math.min(implicitWidth, parent.width - iconBox.width - 40 - callText.implicitWidth)
                text: qreepRow.modelData.title
                color: rootKipQreepList.kipTheme.primaryTextColor
                font.pixelSize: rootKipQreepList.kipTheme.bodyPixelSize
                elide: Text.ElideRight

                Behavior on anchors.leftMargin {
                    NumberAnimation {
                        duration: rootKipQreepList.kipTheme.reducedMotion ? 0 : rootKipQreepList.kipTheme.appMoveDuration
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Text {
                id: callText

                anchors {
                    right: parent.right
                    rightMargin: 10
                    verticalCenter: parent.verticalCenter
                }
                width: Math.min(implicitWidth, parent.width * 0.45)
                horizontalAlignment: Text.AlignRight
                text: qreepRow.modelData.shortName + " " + qreepRow.modelData.name + qreepRow.modelData.params.map(param => " <" + param.name + ">").join("")
                color: rootKipQreepList.kipTheme.secondaryTextColor
                font.family: rootKipQreepList.kipTheme.monoFontFamily
                font.pixelSize: rootKipQreepList.kipTheme.metaPixelSize
                elide: Text.ElideLeft
            }

            MouseArea {
                id: rowMouse

                anchors.fill: parent
                hoverEnabled: true
                onClicked: {
                    rootKipQreepList.currentIndex = qreepRow.index;
                    rootKipQreepList.activated(qreepRow.index);
                }
            }
        }
    }
}
