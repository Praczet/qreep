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
            border.width: 1
            border.color: confirmWindow.t.borderColor

            Column {
                id: confirmContent

                anchors.centerIn: parent
                width: parent.width - confirmWindow.t.confirmCardPadding * 2
                spacing: 14

                // The seconds left. At zero it goes back by itself.
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: rootDisplaysConfirm.service.secondsLeft
                    color: confirmWindow.t.accentColor
                    font.pixelSize: confirmWindow.t.confirmNumberPixelSize
                    font.weight: Font.Light
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: "Keep these display settings?"
                    color: confirmWindow.t.primaryTextColor
                    font.pixelSize: confirmWindow.t.cardTitlePixelSize + 2
                    font.weight: Font.DemiBold
                    wrapMode: Text.Wrap
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: "At zero the old ones come back."
                    color: confirmWindow.t.secondaryTextColor
                    font.pixelSize: confirmWindow.t.bodyPixelSize
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 8

                    Components.QyButton {
                        tokens: rootDisplaysConfirm.theme.modules.qyuiLook
                        text: "Go back"
                        onClicked: rootDisplaysConfirm.service.revert()
                    }

                    Components.QyButton {
                        tokens: rootDisplaysConfirm.theme.modules.qyuiLook
                        text: "Keep"
                        checked: true
                        onClicked: rootDisplaysConfirm.service.keep()
                    }
                }
            }
        }
    }
}
