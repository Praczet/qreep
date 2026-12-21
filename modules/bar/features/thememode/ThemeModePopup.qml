import QtQuick
import Quickshell
import "../../../../components" as Components

// The pill's right click: a dark/light switch, then the light/dark pairs with
// the current one ticked. Picking a pair keeps the mode and changes the pair.
// Every choice replants the desktop, so the popup says so instead of pretending
// it is instant.
PopupWindow {
    id: rootThemeModePopup

    required property QtObject theme
    required property QtObject service
    required property Item anchorItem

    readonly property QtObject tm: theme.modules.bar.thememode

    anchor {
        item: rootThemeModePopup.anchorItem
        rect.x: rootThemeModePopup.anchorItem.width - rootThemeModePopup.width
        rect.y: rootThemeModePopup.theme.modules.bar.popupY(rootThemeModePopup.anchorItem.height, rootThemeModePopup.height, rootThemeModePopup.tm.popupTopOffset)
    }

    implicitWidth: tm.popupWidth
    implicitHeight: card.implicitHeight
    visible: false
    color: "transparent"
    grabFocus: true

    onVisibleChanged: {
        if (visible)
            service.refresh();
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        enabled: rootThemeModePopup.visible
        onActivated: rootThemeModePopup.visible = false
    }

    Rectangle {
        id: card

        width: rootThemeModePopup.width
        implicitHeight: content.implicitHeight + rootThemeModePopup.tm.popupPadding * 2
        radius: rootThemeModePopup.tm.popupRadius
        color: rootThemeModePopup.theme.modules.bar.tooltip.backgroundColor
        border.width: rootThemeModePopup.theme.modules.bar.tooltip.borderWidth
        border.color: rootThemeModePopup.theme.modules.bar.moduleHoverBackgroundColor

        Column {
            id: content

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: rootThemeModePopup.tm.popupPadding
            }
            spacing: rootThemeModePopup.tm.popupRowSpacing

            // Header: glyph, name, what is planted, the switch (on = light).
            Item {
                width: parent.width
                height: rootThemeModePopup.tm.popupRowHeight

                Text {
                    id: glyph

                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: rootThemeModePopup.service.mode === "light" ? rootThemeModePopup.tm.lightIcon : rootThemeModePopup.tm.darkIcon
                    color: rootThemeModePopup.tm.iconColor
                    font.family: rootThemeModePopup.theme.iconFontFamily
                    font.pixelSize: rootThemeModePopup.tm.iconPixelSize
                }

                Column {
                    anchors.left: glyph.right
                    anchors.leftMargin: rootThemeModePopup.tm.popupRowPadding
                    anchors.right: modeSwitch.left
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        text: "Theme"
                        color: rootThemeModePopup.tm.textColor
                        font.pixelSize: rootThemeModePopup.tm.popupTitlePixelSize
                        font.bold: true
                    }

                    Text {
                        width: parent.width
                        text: rootThemeModePopup.service.busy ? "Planting… about a minute" : (rootThemeModePopup.service.known ? (rootThemeModePopup.service.mode === "light" ? "Light" : "Dark") : "No pair for " + rootThemeModePopup.service.profile)
                        color: rootThemeModePopup.tm.mutedTextColor
                        font.pixelSize: rootThemeModePopup.tm.popupMetaPixelSize
                        elide: Text.ElideRight
                    }
                }

                Components.QySwitch {
                    id: modeSwitch

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    tokens: rootThemeModePopup.theme.modules.qyui
                    checked: rootThemeModePopup.service.mode === "light"
                    enabled: rootThemeModePopup.service.canToggle

                    onToggled: rootThemeModePopup.service.toggle()
                }
            }

            Repeater {
                model: rootThemeModePopup.service.pairs

                Rectangle {
                    id: pairRow

                    required property var modelData
                    readonly property bool current: modelData.current.length > 0

                    width: content.width
                    height: rootThemeModePopup.tm.popupRowHeight
                    radius: rootThemeModePopup.tm.popupRowRadius
                    color: current ? rootThemeModePopup.tm.popupSelectedColor : rowHover.hovered ? rootThemeModePopup.theme.modules.bar.moduleHoverBackgroundColor : "transparent"
                    opacity: rootThemeModePopup.service.busy && !current ? 0.5 : 1

                    HoverHandler {
                        id: rowHover

                        cursorShape: rootThemeModePopup.service.busy ? Qt.ArrowCursor : Qt.PointingHandCursor
                    }

                    TapHandler {
                        enabled: !rootThemeModePopup.service.busy && !pairRow.current
                        onTapped: rootThemeModePopup.service.usePair(pairRow.modelData)
                    }

                    Column {
                        anchors.left: parent.left
                        anchors.leftMargin: rootThemeModePopup.tm.popupRowPadding
                        anchors.right: mark.left
                        anchors.verticalCenter: parent.verticalCenter

                        Text {
                            text: pairRow.modelData.label
                            color: pairRow.current ? rootThemeModePopup.tm.popupAccentColor : rootThemeModePopup.tm.textColor
                            font.pixelSize: rootThemeModePopup.tm.popupBodyPixelSize
                            font.bold: pairRow.current
                        }

                        Text {
                            width: parent.width
                            text: pairRow.modelData.detail
                            color: rootThemeModePopup.tm.mutedTextColor
                            font.pixelSize: rootThemeModePopup.tm.popupMetaPixelSize
                            elide: Text.ElideRight
                        }
                    }

                    Text {
                        id: mark

                        anchors.right: parent.right
                        anchors.rightMargin: rootThemeModePopup.tm.popupRowPadding
                        anchors.verticalCenter: parent.verticalCenter
                        width: rootThemeModePopup.tm.popupMarkPixelSize
                        text: pairRow.current ? rootThemeModePopup.tm.popupMarkIcon : ""
                        color: rootThemeModePopup.tm.popupAccentColor
                        font.family: rootThemeModePopup.theme.iconFontFamily
                        font.pixelSize: rootThemeModePopup.tm.popupMarkPixelSize
                    }
                }
            }

            Text {
                width: parent.width
                text: rootThemeModePopup.service.error.length > 0 ? rootThemeModePopup.service.error : "Each switch replants the desktop from the current wallpaper. Pairs come from profiles with \"mode\" and \"counterpart\"."
                color: rootThemeModePopup.service.error.length > 0 ? rootThemeModePopup.tm.errorColor : rootThemeModePopup.tm.mutedTextColor
                font.pixelSize: rootThemeModePopup.tm.popupMetaPixelSize
                wrapMode: Text.WordWrap
            }
        }
    }
}
