import QtQuick
import Quickshell

// The shelf as a normal window, the default. It stays while you read pages in Platen.
// Hyprland floats it by its title.
FloatingWindow {
    id: rootPlatenShelfWindow

    required property QtObject st
    required property QtObject library
    readonly property alias shelf: shelf

    signal closeRequested

    title: "Qreep Books"
    implicitWidth: st.windowWidth
    implicitHeight: st.windowHeight
    minimumSize: Qt.size(820, 640)
    color: st.windowColor

    // Closed by Hyprland (killactive): tell the controller.
    onClosed: closeRequested()

    PlatenShelf {
        id: shelf

        anchors.fill: parent
        standalone: true
        modeHint: "Ctrl+Enter: full screen"
        radius: 0
        border.width: 0
        pt: rootPlatenShelfWindow.st
        library: rootPlatenShelfWindow.library
    }
}
