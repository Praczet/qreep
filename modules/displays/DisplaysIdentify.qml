import QtQuick
import Quickshell
import Quickshell.Wayland

// "Which one is that?": a big card in the middle of the monitor you clicked.
// One window per screen, because a window cannot be told to change output.
// The OSD only knows screen edges and has no idea which screen it is on.
Variants {
    id: rootDisplaysIdentify

    required property QtObject theme
    required property QtObject service

    model: Quickshell.screens

    PanelWindow {
        id: identifyWindow

        required property var modelData
        readonly property QtObject t: rootDisplaysIdentify.theme.modules.displays
        readonly property var monitor: rootDisplaysIdentify.service.monitorNamed(rootDisplaysIdentify.service.identifyName)

        screen: modelData
        visible: rootDisplaysIdentify.service.identifyName === modelData.name
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        exclusiveZone: 0
        // Empty mask: look at it all you like, clicks go straight through.
        mask: Region {}

        WlrLayershell.namespace: "qreep-displays-identify"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        Rectangle {
            anchors.centerIn: parent
            width: identifyWindow.t.identifyCardWidth
            height: identifyContent.implicitHeight + identifyWindow.t.identifyCardPadding * 2
            radius: identifyWindow.t.identifyCardRadius
            color: identifyWindow.t.overlayCardColor
            border.width: identifyWindow.t.cardSelectedBorderWidth
            border.color: identifyWindow.t.accentColor

            Column {
                id: identifyContent

                anchors.centerIn: parent
                width: parent.width - identifyWindow.t.identifyCardPadding * 2
                spacing: 6

                // Centred on the drawn shape: Nerd Font glyphs sit off-centre
                // inside their own character cell.
                Text {
                    x: (parent.width - iconMetrics.tightBoundingRect.width) / 2 - iconMetrics.tightBoundingRect.x
                    text: iconMetrics.text
                    color: identifyWindow.t.accentColor
                    font: iconMetrics.font

                    TextMetrics {
                        id: iconMetrics

                        text: identifyWindow.monitor && identifyWindow.monitor.internal ? identifyWindow.t.internalIcon : identifyWindow.t.externalIcon
                        font.family: identifyWindow.t.iconFontFamily
                        font.pixelSize: identifyWindow.t.identifyIconPixelSize
                    }
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: identifyWindow.monitor ? identifyWindow.monitor.label : ""
                    color: identifyWindow.t.primaryTextColor
                    font.pixelSize: identifyWindow.t.identifyTitlePixelSize
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: identifyWindow.monitor ? identifyWindow.monitor.name + " · " + identifyWindow.monitor.pixelWidth + "×" + identifyWindow.monitor.pixelHeight : ""
                    color: identifyWindow.t.secondaryTextColor
                    font.pixelSize: identifyWindow.t.identifySubtitlePixelSize
                }
            }
        }
    }
}
