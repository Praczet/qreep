import QtQuick
import QtQuick.Effects
import Quickshell
import "../../../../components" as Components

// The pill's right click: on/off, and a volume slider for the keyboard and
// the mouse. Dragging is live; letting go saves to settings.json. A device
// that is not running keeps its slider, greyed out: the value still applies
// the next time it starts. Escape or a click elsewhere closes it.
PopupWindow {
    id: rootWayvibesPopup

    required property QtObject theme
    required property QtObject service
    required property Item anchorItem

    readonly property QtObject tokens: theme.modules.bar.wayvibes

    anchor {
        item: rootWayvibesPopup.anchorItem
        rect.x: rootWayvibesPopup.anchorItem.width - rootWayvibesPopup.width
        rect.y: rootWayvibesPopup.theme.modules.bar.popupY(rootWayvibesPopup.anchorItem.height, rootWayvibesPopup.height, rootWayvibesPopup.tokens.popupTopOffset)
    }

    implicitWidth: tokens.popupWidth
    implicitHeight: card.implicitHeight
    visible: false
    color: "transparent"
    grabFocus: true

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        enabled: rootWayvibesPopup.visible
        onActivated: rootWayvibesPopup.visible = false
    }

    Rectangle {
        id: card

        width: rootWayvibesPopup.width
        implicitHeight: content.implicitHeight + rootWayvibesPopup.tokens.popupPadding * 2
        radius: rootWayvibesPopup.tokens.popupRadius
        color: rootWayvibesPopup.theme.modules.bar.tooltip.backgroundColor
        border.width: rootWayvibesPopup.theme.modules.bar.tooltip.borderWidth
        border.color: rootWayvibesPopup.theme.modules.bar.moduleHoverBackgroundColor

        Column {
            id: content

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: rootWayvibesPopup.tokens.popupPadding
            }
            spacing: rootWayvibesPopup.tokens.popupRowSpacing

            // Header: keycap, name, profile, switch.
            Item {
                width: parent.width
                height: rootWayvibesPopup.tokens.popupHeaderHeight

                Image {
                    id: keycap

                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: rootWayvibesPopup.tokens.iconWidth
                    height: rootWayvibesPopup.tokens.iconPixelSize
                    source: rootWayvibesPopup.service.running ? rootWayvibesPopup.tokens.onIcon : rootWayvibesPopup.tokens.offIcon
                    sourceSize.width: width * 2
                    sourceSize.height: height * 2
                    fillMode: Image.PreserveAspectFit
                    visible: false
                }

                MultiEffect {
                    anchors.fill: keycap
                    source: keycap
                    colorization: 1
                    colorizationColor: rootWayvibesPopup.service.running ? rootWayvibesPopup.tokens.onColor : rootWayvibesPopup.tokens.offColor
                }

                Column {
                    anchors.left: keycap.right
                    anchors.leftMargin: rootWayvibesPopup.tokens.popupRowSpacing
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        text: "Wayvibes"
                        color: rootWayvibesPopup.tokens.textColor
                        font.pixelSize: rootWayvibesPopup.tokens.popupTitlePixelSize
                        font.bold: true
                    }

                    Text {
                        text: rootWayvibesPopup.service.busy ? (rootWayvibesPopup.service.pendingAction === "start" ? "Starting…" : "Stopping…") : rootWayvibesPopup.service.running ? "Profile " + rootWayvibesPopup.service.profile : "Off"
                        color: rootWayvibesPopup.tokens.mutedTextColor
                        font.pixelSize: rootWayvibesPopup.tokens.popupMetaPixelSize
                    }
                }

                Components.QySwitch {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    tokens: rootWayvibesPopup.theme.modules.qyui
                    checked: rootWayvibesPopup.service.running
                    enabled: !rootWayvibesPopup.service.busy

                    onToggled: rootWayvibesPopup.service.toggle()
                }
            }

            Repeater {
                model: [
                    {
                        role: "keyboard",
                        label: "Keyboard"
                    },
                    {
                        role: "mouse",
                        label: "Mouse"
                    }
                ]

                Column {
                    id: volumeRow

                    required property var modelData
                    readonly property string role: modelData.role
                    readonly property bool adjustable: role === "keyboard" ? rootWayvibesPopup.service.keyboardAdjustable : rootWayvibesPopup.service.mouseAdjustable
                    readonly property int saved: rootWayvibesPopup.service.savedVolume(role)

                    width: content.width
                    spacing: rootWayvibesPopup.tokens.popupLabelSpacing

                    Item {
                        width: parent.width
                        height: label.implicitHeight

                        Text {
                            id: label

                            anchors.left: parent.left
                            text: volumeRow.modelData.label + (volumeRow.adjustable ? "" : "  ·  not running")
                            color: volumeRow.adjustable ? rootWayvibesPopup.tokens.textColor : rootWayvibesPopup.tokens.mutedTextColor
                            font.pixelSize: rootWayvibesPopup.tokens.popupBodyPixelSize
                        }

                        Text {
                            anchors.right: parent.right
                            text: slider.shownValue + "%"
                            color: rootWayvibesPopup.tokens.mutedTextColor
                            font.pixelSize: rootWayvibesPopup.tokens.popupMetaPixelSize
                        }
                    }

                    // Usable while the device is off too: it sets what the
                    // next start gets. Only the greying says nothing plays.
                    Components.QySlider {
                        id: slider

                        width: parent.width
                        tokens: rootWayvibesPopup.theme.modules.qyui
                        value: volumeRow.saved
                        step: rootWayvibesPopup.tokens.volumeStep
                        opacity: volumeRow.adjustable ? 1 : 0.5

                        onMoved: value => rootWayvibesPopup.service.previewVolume(volumeRow.role, value)
                        onCommitted: value => rootWayvibesPopup.service.saveVolume(volumeRow.role, value)
                    }
                }
            }

            Text {
                width: parent.width
                text: "Scales the stream; wayvibes-manager's -v stays the base level."
                color: rootWayvibesPopup.tokens.mutedTextColor
                font.pixelSize: rootWayvibesPopup.tokens.popupMetaPixelSize
                wrapMode: Text.WordWrap
            }
        }
    }
}
