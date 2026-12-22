import QtQuick
import Quickshell

// Triage as a normal window: move it, resize it, send it to another workspace,
// Alt-Tab to it. Same body as the full-screen page; Ctrl+Enter goes back there.
// Hyprland tiles it unless a window rule floats the title "Qreep Triage".
FloatingWindow {
    id: rootTriageWindow

    required property QtObject theme
    required property QtObject service
    property bool canUpdate: false

    signal closeRequested
    signal updateRequested
    signal modeToggleRequested

    title: "Qreep Triage"
    implicitWidth: theme.modules.triage.windowWidth
    implicitHeight: theme.modules.triage.windowHeight
    color: theme.modules.triage.windowColor

    // Closed by Hyprland (killactive, the close button): tell the controller.
    onClosed: rootTriageWindow.closeRequested()

    Component.onCompleted: body.focusSearch()

    TriageBody {
        id: body

        anchors.fill: parent
        theme: rootTriageWindow.theme
        service: rootTriageWindow.service
        canUpdate: rootTriageWindow.canUpdate
        windowed: true

        onCloseRequested: rootTriageWindow.closeRequested()
        onUpdateRequested: rootTriageWindow.updateRequested()
        onModeToggleRequested: rootTriageWindow.modeToggleRequested()
    }
}
