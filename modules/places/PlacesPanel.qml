import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Places as a full-screen page, like Triage: the wallpaper blurred under a scrim,
// and what PlacesWindow shows lies straight on it.
PanelWindow {
    id: rootPlacesPanel

    required property QtObject theme
    required property QtObject service
    required property bool panelOpen
    property QtObject kipController: null
    property QtObject questLogController: null
    property real presence: 0
    readonly property QtObject pt: theme.modules.places

    signal closeRequested
    signal openRequested
    signal modeToggleRequested

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    // The page blurs the wallpaper itself; the layer must not be blurred again.
    WlrLayershell.namespace: "qreep-places"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: panelOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: panelOpen ? null : passThrough

    // While it leaves, clicks and the keyboard go to whatever is underneath.
    Region {
        id: passThrough
    }

    // The first frame is empty on purpose, or there is nothing to fade from.
    Component.onCompleted: Qt.callLater(() => presence = panelOpen ? 1 : 0)
    onPanelOpenChanged: presence = panelOpen ? 1 : 0

    Behavior on presence {
        NumberAnimation {
            duration: rootPlacesPanel.pt.pageFadeDuration
            easing.type: Easing.OutCubic
        }
    }

    FileView {
        id: wallpaperFile

        path: rootPlacesPanel.theme.modules.wallpaper.currentWallpaperFile
        blockLoading: true
        printErrors: false
    }

    Image {
        id: wallpaper

        anchors.fill: parent
        source: wallpaperFile.text().trim().length > 0 ? "file://" + wallpaperFile.text().trim() : ""
        cache: false
        sourceSize.width: 480
        fillMode: Image.PreserveAspectCrop
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: wallpaper
        opacity: rootPlacesPanel.presence
        blurEnabled: true
        blur: 1
        blurMax: 48
        autoPaddingEnabled: false
    }

    Rectangle {
        anchors.fill: parent
        color: rootPlacesPanel.pt.scrimColor
        opacity: rootPlacesPanel.presence
    }

    // A click beside the page closes it; the body keeps its own clicks.
    MouseArea {
        anchors.fill: parent
        onClicked: rootPlacesPanel.closeRequested()
    }

    PlacesBody {
        id: body

        anchors.centerIn: parent
        height: Math.round(parent.height * rootPlacesPanel.pt.pageHeightRatio)
        width: Math.min(parent.width - rootPlacesPanel.pt.screenMargin * 2, Math.round(height * rootPlacesPanel.pt.panelAspect))
        windowed: false
        theme: rootPlacesPanel.theme
        service: rootPlacesPanel.service
        panelOpen: rootPlacesPanel.panelOpen
        kipController: rootPlacesPanel.kipController
        questLogController: rootPlacesPanel.questLogController

        onCloseRequested: rootPlacesPanel.closeRequested()
        onOpenRequested: rootPlacesPanel.openRequested()
        onModeToggleRequested: rootPlacesPanel.modeToggleRequested()
    }
}
