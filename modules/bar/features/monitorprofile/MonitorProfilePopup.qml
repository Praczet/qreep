import QtQuick
import Quickshell

// The pill's right click: pick a profile for the screens connected now.
// Picking one closes the popup; the countdown prompt takes it from there.
PopupWindow {
    id: rootMonitorProfilePopup

    required property QtObject theme
    required property QtObject controller
    required property Item anchorItem

    readonly property QtObject mt: theme.modules.bar.monitorProfile
    readonly property QtObject dt: theme.modules.displays

    anchor {
        item: rootMonitorProfilePopup.anchorItem
        rect.x: rootMonitorProfilePopup.anchorItem.width - rootMonitorProfilePopup.width
        rect.y: rootMonitorProfilePopup.theme.modules.bar.popupY(rootMonitorProfilePopup.anchorItem.height, rootMonitorProfilePopup.height, rootMonitorProfilePopup.mt.popupTopOffset)
    }

    implicitWidth: mt.popupWidth
    implicitHeight: card.implicitHeight
    visible: false
    color: "transparent"
    grabFocus: true

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        enabled: rootMonitorProfilePopup.visible
        onActivated: rootMonitorProfilePopup.visible = false
    }

    Rectangle {
        id: card

        width: rootMonitorProfilePopup.width
        implicitHeight: content.implicitHeight + rootMonitorProfilePopup.mt.popupPadding * 2
        radius: rootMonitorProfilePopup.mt.popupRadius
        color: rootMonitorProfilePopup.theme.modules.bar.tooltip.backgroundColor
        border.width: rootMonitorProfilePopup.theme.modules.bar.tooltip.borderWidth
        border.color: rootMonitorProfilePopup.theme.modules.bar.moduleHoverBackgroundColor

        Column {
            id: content

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: rootMonitorProfilePopup.mt.popupPadding
            }
            spacing: rootMonitorProfilePopup.mt.popupRowSpacing

            Text {
                text: "Display profile"
                color: rootMonitorProfilePopup.dt.primaryTextColor
                font.pixelSize: rootMonitorProfilePopup.mt.popupTitlePixelSize
                font.bold: true
            }

            Repeater {
                model: rootMonitorProfilePopup.controller.service.profileChoices

                Rectangle {
                    id: profileRow

                    required property var modelData

                    width: content.width
                    height: rootMonitorProfilePopup.mt.popupRowHeight
                    radius: rootMonitorProfilePopup.mt.popupRowRadius
                    color: modelData.active ? rootMonitorProfilePopup.dt.cardSelectedColor : rowHover.hovered ? rootMonitorProfilePopup.theme.modules.bar.moduleHoverBackgroundColor : "transparent"

                    HoverHandler {
                        id: rowHover

                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: {
                            rootMonitorProfilePopup.visible = false;
                            rootMonitorProfilePopup.controller.service.activateProfile(profileRow.modelData.id);
                        }
                    }

                    Text {
                        anchors {
                            left: parent.left
                            right: parent.right
                            leftMargin: rootMonitorProfilePopup.mt.popupRowPadding
                            rightMargin: rootMonitorProfilePopup.mt.popupRowPadding
                            verticalCenter: parent.verticalCenter
                        }
                        text: profileRow.modelData.text
                        color: profileRow.modelData.active ? rootMonitorProfilePopup.dt.accentColor : rootMonitorProfilePopup.dt.primaryTextColor
                        font.pixelSize: rootMonitorProfilePopup.mt.popupBodyPixelSize
                        font.bold: profileRow.modelData.active
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }
}
