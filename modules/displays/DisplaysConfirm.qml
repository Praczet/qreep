import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../components" as Components

// "Keep these settings?" on every screen, on top of everything. Not inside the
// Displays window: a bad layout may have moved that window somewhere you
// cannot see, which is the exact moment you need this.
Variants {
    id: rootDisplaysConfirm

    required property QtObject theme
    required property QtObject service

    model: Quickshell.screens

    PanelWindow {
        id: confirmWindow

        required property var modelData
        readonly property QtObject t: rootDisplaysConfirm.theme.modules.displays

        screen: modelData
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        exclusiveZone: 0
        mask: Region {
            item: confirmCard
        }

        WlrLayershell.namespace: "qreep-displays-confirm"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        Rectangle {
            id: confirmCard

            anchors.centerIn: parent
            width: confirmWindow.t.confirmCardWidth
            height: confirmContent.implicitHeight + confirmWindow.t.confirmCardPadding * 2
            radius: confirmWindow.t.confirmCardRadius
            color: confirmWindow.t.overlayCardColor
            border.width: confirmWindow.t.cardSelectedBorderWidth
            border.color: confirmWindow.t.accentColor

            Column {
                id: confirmContent

                anchors.centerIn: parent
                width: parent.width - confirmWindow.t.confirmCardPadding * 2
                spacing: 14

                Text {
                    width: parent.width
                    text: "Keep these display settings?"
                    color: confirmWindow.t.primaryTextColor
                    font.pixelSize: confirmWindow.t.cardTitlePixelSize + 2
                    font.weight: Font.DemiBold
                    wrapMode: Text.Wrap
                }

                Text {
                    width: parent.width
                    text: "Going back in " + rootDisplaysConfirm.service.secondsLeft + " s."
                    color: confirmWindow.t.secondaryTextColor
                    font.pixelSize: confirmWindow.t.bodyPixelSize
                }

                Row {
                    anchors.right: parent.right
                    spacing: 8

                    Components.QyButton {
                        tokens: rootDisplaysConfirm.theme.modules.qyui
                        text: "Go back"
                        onClicked: rootDisplaysConfirm.service.revert()
                    }

                    Components.QyButton {
                        tokens: rootDisplaysConfirm.theme.modules.qyui
                        text: "Keep"
                        checked: true
                        onClicked: rootDisplaysConfirm.service.keep()
                    }
                }
            }
        }
    }
}
