import QtQuick
import Quickshell

// Displays as a normal window, the default. Hyprland floats it by its title.
FloatingWindow {
    id: rootDisplaysWindow

    required property QtObject theme
    required property QtObject service

    signal closeRequested
    signal modeToggleRequested

    title: "Qreep Displays"
    implicitWidth: theme.modules.displays.windowWidth
    implicitHeight: theme.modules.displays.windowHeight
    color: "transparent"
    surfaceFormat.opaque: false

    onClosed: closeRequested()

    Rectangle {
        anchors.fill: parent
        radius: rootDisplaysWindow.theme.modules.displays.panelRadius
        color: rootDisplaysWindow.theme.modules.displays.panelColor
        border.width: 1
        border.color: rootDisplaysWindow.theme.modules.displays.borderColor
    }

    DisplaysBody {
        anchors.fill: parent
        anchors.margins: rootDisplaysWindow.theme.modules.displays.panelPadding
        theme: rootDisplaysWindow.theme
        service: rootDisplaysWindow.service

        onModeToggleRequested: rootDisplaysWindow.modeToggleRequested()
        onCloseRequested: rootDisplaysWindow.closeRequested()
    }
}
