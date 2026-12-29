import QtQuick
import Quickshell

// The city as a normal window. Same body as the full-screen page; Ctrl+Enter goes back.
// Hyprland tiles it unless a window rule floats the title "Qreep City".
FloatingWindow {
    id: rootCityWindow

    required property QtObject theme
    required property QtObject service

    signal closeRequested
    signal modeToggleRequested
    signal lookToggleRequested

    title: "Qreep City"
    implicitWidth: theme.modules.city.windowWidth
    implicitHeight: theme.modules.city.windowHeight
    color: theme.modules.city.windowColor

    // Closed by Hyprland (killactive, the close button): tell the controller.
    onClosed: rootCityWindow.closeRequested()

    CityBody {
        anchors.fill: parent
        ct: rootCityWindow.theme.modules.city
        service: rootCityWindow.service
        windowed: true

        onCloseRequested: rootCityWindow.closeRequested()
        onModeToggleRequested: rootCityWindow.modeToggleRequested()
        onLookToggleRequested: rootCityWindow.lookToggleRequested()
    }
}
