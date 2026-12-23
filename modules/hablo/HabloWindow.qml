import QtQuick
import Quickshell

// Q-Hablo as a normal window, the default. Hyprland floats it by its title.
FloatingWindow {
    id: rootHabloWindow

    required property QtObject theme
    readonly property alias slot: slot

    signal closeRequested

    title: "Qreep Hablo"
    implicitWidth: theme.modules.hablo.windowWidth
    implicitHeight: theme.modules.hablo.windowHeight
    color: "transparent"
    surfaceFormat.opaque: false

    onClosed: closeRequested()

    Item {
        id: slot

        anchors.fill: parent
    }
}
