import QtQuick
import Quickshell
import "../../../../components" as Components

// The pill's left click: an On/Off switch, and while on, the presets with the
// current one ticked. Picking a preset keeps the popup open so you can compare;
// Escape or a click elsewhere closes it.
PopupWindow {
    id: rootNightLightPopup

    required property QtObject theme
    required property QtObject controller
    required property Item anchorItem

    readonly property QtObject nt: theme.modules.nightlight

    anchor {
        item: rootNightLightPopup.anchorItem
        rect.x: rootNightLightPopup.anchorItem.width - rootNightLightPopup.width
        rect.y: rootNightLightPopup.theme.modules.bar.popupY(rootNightLightPopup.anchorItem.height, rootNightLightPopup.height, rootNightLightPopup.nt.popupTopOffset)
    }

    implicitWidth: nt.popupWidth
    implicitHeight: card.implicitHeight
    visible: false
    color: "transparent"
    grabFocus: true

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        enabled: rootNightLightPopup.visible
        onActivated: rootNightLightPopup.visible = false
    }

    Rectangle {
        id: card

        width: rootNightLightPopup.width
        implicitHeight: content.implicitHeight + rootNightLightPopup.nt.popupPadding * 2
        radius: rootNightLightPopup.nt.popupRadius
        color: rootNightLightPopup.theme.modules.bar.tooltip.backgroundColor
        border.width: rootNightLightPopup.theme.modules.bar.tooltip.borderWidth
        border.color: rootNightLightPopup.theme.modules.bar.moduleHoverBackgroundColor

        Column {
            id: content

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: rootNightLightPopup.nt.popupPadding
            }
            spacing: rootNightLightPopup.nt.popupRowSpacing

            // Header: moon, name, current value, switch.
            Item {
                width: parent.width
                height: rootNightLightPopup.nt.popupRowHeight

                Text {
                    id: moon

                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: rootNightLightPopup.nt.icon
                    color: rootNightLightPopup.controller.active ? rootNightLightPopup.nt.tint(rootNightLightPopup.controller.temperature) : rootNightLightPopup.nt.offColor
                    font.family: rootNightLightPopup.theme.iconFontFamily
                    font.pixelSize: rootNightLightPopup.nt.iconPixelSize
                }

                Column {
                    anchors.left: moon.right
                    anchors.leftMargin: rootNightLightPopup.nt.contentSpacing
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        text: "Night light"
                        color: rootNightLightPopup.nt.textColor
                        font.pixelSize: rootNightLightPopup.nt.popupTitlePixelSize
                        font.bold: true
                    }

                    Text {
                        text: rootNightLightPopup.controller.active ? rootNightLightPopup.controller.temperature + "K" : "Off"
                        color: rootNightLightPopup.nt.offColor
                        font.pixelSize: rootNightLightPopup.nt.popupMetaPixelSize
                    }
                }

                Components.QySwitch {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    tokens: rootNightLightPopup.theme.modules.qyui
                    checked: rootNightLightPopup.controller.active

                    onToggled: rootNightLightPopup.controller.toggle()
                }
            }

            Repeater {
                model: rootNightLightPopup.controller.active ? rootNightLightPopup.nt.presetOrder : []

                Rectangle {
                    id: presetRow

                    required property string modelData
                    readonly property int kelvin: rootNightLightPopup.nt.presets[modelData]
                    readonly property bool current: rootNightLightPopup.controller.presetName === modelData

                    width: content.width
                    height: rootNightLightPopup.nt.popupRowHeight
                    radius: rootNightLightPopup.nt.popupRowRadius
                    color: current ? rootNightLightPopup.nt.popupSelectedColor : rowHover.hovered ? rootNightLightPopup.theme.modules.bar.moduleHoverBackgroundColor : "transparent"

                    HoverHandler {
                        id: rowHover

                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: rootNightLightPopup.controller.applyPreset(presetRow.modelData)
                    }

                    // A dot in the colour the moon takes at this temperature.
                    Rectangle {
                        id: swatch

                        anchors.left: parent.left
                        anchors.leftMargin: rootNightLightPopup.nt.popupRowPadding
                        anchors.verticalCenter: parent.verticalCenter
                        width: rootNightLightPopup.nt.popupSwatchSize
                        height: width
                        radius: width / 2
                        color: rootNightLightPopup.nt.tint(presetRow.kelvin)
                    }

                    Text {
                        anchors.left: swatch.right
                        anchors.leftMargin: rootNightLightPopup.nt.popupRowPadding
                        anchors.verticalCenter: parent.verticalCenter
                        text: presetRow.modelData.charAt(0).toUpperCase() + presetRow.modelData.slice(1)
                        color: presetRow.current ? rootNightLightPopup.nt.popupAccentColor : rootNightLightPopup.nt.textColor
                        font.pixelSize: rootNightLightPopup.nt.popupBodyPixelSize
                        font.bold: presetRow.current
                    }

                    Text {
                        anchors.right: mark.left
                        anchors.rightMargin: rootNightLightPopup.nt.popupRowPadding
                        anchors.verticalCenter: parent.verticalCenter
                        text: presetRow.kelvin + "K"
                        color: rootNightLightPopup.nt.offColor
                        font.pixelSize: rootNightLightPopup.nt.popupMetaPixelSize
                    }

                    Text {
                        id: mark

                        anchors.right: parent.right
                        anchors.rightMargin: rootNightLightPopup.nt.popupRowPadding
                        anchors.verticalCenter: parent.verticalCenter
                        width: rootNightLightPopup.nt.popupMarkPixelSize
                        text: presetRow.current ? rootNightLightPopup.nt.popupMarkIcon : ""
                        color: rootNightLightPopup.nt.popupAccentColor
                        font.family: rootNightLightPopup.theme.iconFontFamily
                        font.pixelSize: rootNightLightPopup.nt.popupMarkPixelSize
                    }
                }
            }

            Text {
                width: parent.width
                text: "Scroll the pill to fine-tune, " + rootNightLightPopup.nt.stepKelvin + "K a step."
                color: rootNightLightPopup.nt.offColor
                font.pixelSize: rootNightLightPopup.nt.popupMetaPixelSize
                wrapMode: Text.WordWrap
            }
        }
    }
}
