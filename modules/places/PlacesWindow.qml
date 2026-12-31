import QtQuick
import Quickshell

// Places as a normal Hyprland window: move it, resize it, float it.
FloatingWindow {
    id: rootPlacesWindow

    required property QtObject theme
    required property QtObject service
    required property bool panelOpen
    property QtObject kipController: null
    property QtObject questLogController: null
    // The monitor that had focus on open. Only the first size comes from it;
    // after that Hyprland owns size and position, like Prism.
    property var targetScreen: null
    readonly property QtObject pt: theme.modules.places

    signal closeRequested
    signal openRequested
    signal modeToggleRequested

    title: "Qreep Places"
    implicitWidth: pt.panelWidthFor(targetScreen ? targetScreen.width : 1920, targetScreen ? targetScreen.height : 1080)
    implicitHeight: pt.panelHeightFor(targetScreen ? targetScreen.width : 1920, targetScreen ? targetScreen.height : 1080)
    color: "transparent"
    surfaceFormat.opaque: false

    onClosed: rootPlacesWindow.closeRequested()

    PlacesBody {
        id: body

        anchors.fill: parent
        theme: rootPlacesWindow.theme
        service: rootPlacesWindow.service
        panelOpen: rootPlacesWindow.panelOpen
        kipController: rootPlacesWindow.kipController
        questLogController: rootPlacesWindow.questLogController

        onCloseRequested: rootPlacesWindow.closeRequested()
        onOpenRequested: rootPlacesWindow.openRequested()
        onModeToggleRequested: rootPlacesWindow.modeToggleRequested()
    }
}
