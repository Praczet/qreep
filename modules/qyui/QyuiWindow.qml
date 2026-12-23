import QtQuick
import Quickshell

// QyUI as a normal window, the default. Hyprland floats it by its title.
FloatingWindow {
    id: rootQyuiWindow

    required property QtObject theme
    property var bar: null
    property var schedule: null
    property string currentPage: "bar"

    signal closeRequested
    signal modeToggleRequested
    signal pageRequested(string page)

    title: "Qreep QyUI"
    implicitWidth: theme.modules.qyuiLook.windowWidth
    implicitHeight: theme.modules.qyuiLook.windowHeight
    color: "transparent"
    surfaceFormat.opaque: false

    onClosed: closeRequested()

    QyuiBody {
        anchors.fill: parent
        theme: rootQyuiWindow.theme
        bar: rootQyuiWindow.bar
        schedule: rootQyuiWindow.schedule
        currentPage: rootQyuiWindow.currentPage

        onPageRequested: page => rootQyuiWindow.pageRequested(page)
        onModeToggleRequested: rootQyuiWindow.modeToggleRequested()
        onCloseRequested: rootQyuiWindow.closeRequested()
    }
}
