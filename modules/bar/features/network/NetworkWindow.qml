import QtQuick
import Quickshell

// Network as a normal window, the default. Hyprland floats it by its title, which is
// why it still carries the name of the Wi-Fi manager it grew out of.
FloatingWindow {
    id: rootNetworkWindow

    required property QtObject theme
    required property QtObject service
    property string section: "wifi"
    readonly property QtObject nt: theme.modules.bar.network

    signal closeRequested
    signal modeToggleRequested
    signal sectionRequested(string section)

    title: "Qreep Wi-Fi"
    implicitWidth: nt.windowWidth
    implicitHeight: nt.windowHeight
    color: "transparent"
    surfaceFormat.opaque: false

    onClosed: closeRequested()

    Rectangle {
        anchors.fill: parent
        radius: rootNetworkWindow.nt.windowRadius
        color: rootNetworkWindow.nt.panelColor
        border.width: 1
        border.color: rootNetworkWindow.nt.borderColor
    }

    NetworkBody {
        anchors.fill: parent
        anchors.margins: rootNetworkWindow.nt.windowPadding
        theme: rootNetworkWindow.theme
        service: rootNetworkWindow.service
        section: rootNetworkWindow.section

        onSectionRequested: section => rootNetworkWindow.sectionRequested(section)
        onModeToggleRequested: rootNetworkWindow.modeToggleRequested()
        onCloseRequested: rootNetworkWindow.closeRequested()
    }
}
