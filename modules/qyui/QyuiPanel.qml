import QtQuick
import Quickshell
import "../../components" as Components

FloatingWindow {
    id: rootQyuiPanel

    required property QtObject theme
    property var bar: null
    readonly property QtObject t: theme.modules.qyui
    readonly property QtObject config: theme.config

    signal closeRequested

    title: "Qreep QyUI"
    implicitWidth: t.windowWidth
    implicitHeight: t.windowHeight
    color: "transparent"
    surfaceFormat.opaque: false

    onClosed: closeRequested()

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        onActivated: rootQyuiPanel.closeRequested()
    }

    Rectangle {
        anchors.fill: parent
        radius: rootQyuiPanel.t.panelRadius
        color: rootQyuiPanel.t.panelColor
        border.width: 1
        border.color: rootQyuiPanel.t.borderColor

        Item {
            id: header

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: rootQyuiPanel.t.panelPadding
            }
            height: rootQyuiPanel.t.buttonHeight

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "QyUI"
                color: rootQyuiPanel.t.primaryTextColor
                font.pixelSize: rootQyuiPanel.t.titlePixelSize
                font.bold: true
            }

            Components.QyButton {
                anchors {
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                }
                tokens: rootQyuiPanel.t
                icon: "󰈮"
                text: "Open settings.json"
                onClicked: Quickshell.execDetached(rootQyuiPanel.t.editCommand.concat([rootQyuiPanel.config.path]))
            }
        }

        Rectangle {
            id: banner

            anchors {
                left: parent.left
                right: parent.right
                top: header.bottom
                margins: rootQyuiPanel.config.fileBroken ? rootQyuiPanel.t.panelPadding : 0
            }
            height: rootQyuiPanel.config.fileBroken ? rootQyuiPanel.t.bannerHeight : 0
            visible: rootQyuiPanel.config.fileBroken
            radius: rootQyuiPanel.t.controlRadius
            color: rootQyuiPanel.t.bannerColor
            border.width: 1
            border.color: rootQyuiPanel.t.errorColor

            Text {
                anchors.centerIn: parent
                text: "settings.json is not valid JSON. Nothing here will save until the file is fixed."
                color: rootQyuiPanel.t.primaryTextColor
                font.pixelSize: rootQyuiPanel.t.bodyPixelSize
            }
        }

        QyuiBarPage {
            anchors {
                left: parent.left
                right: parent.right
                top: banner.bottom
                bottom: parent.bottom
                margins: rootQyuiPanel.t.panelPadding
            }
            theme: rootQyuiPanel.theme
            bar: rootQyuiPanel.bar
        }
    }
}
