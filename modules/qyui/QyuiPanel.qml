import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// QyUI as a full-screen page, like Triage: the wallpaper blurred under a scrim, and
// the cards straight on it.
PanelWindow {
    id: rootQyuiPanel

    required property QtObject theme
    property var bar: null
    property var schedule: null
    property string currentPage: "bar"
    property bool panelOpen: true
    readonly property QtObject t: theme.modules.qyuiLook

    signal closeRequested
    signal modeToggleRequested
    signal pageRequested(string page)

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    // The page blurs the wallpaper itself; the layer must not be blurred again.
    WlrLayershell.namespace: "qreep-qyui"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: panelOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: panelOpen ? null : passThrough

    // While it leaves, clicks and the keyboard go to whatever is underneath.
    Region {
        id: passThrough
    }

    FileView {
        id: wallpaperFile

        path: rootQyuiPanel.theme.modules.wallpaper.currentWallpaperFile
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
        opacity: body.frameEntrance.backdrop()
        blurEnabled: true
        blur: 1
        blurMax: 48
        autoPaddingEnabled: false
    }

    Rectangle {
        anchors.fill: parent
        color: rootQyuiPanel.t.scrimColor
        opacity: body.frameEntrance.backdrop()
    }

    // A click beside the page closes it; a click in it, even on nothing, does not.
    MouseArea {
        anchors.fill: parent
        onClicked: rootQyuiPanel.closeRequested()
    }

    MouseArea {
        anchors.fill: body
    }

    QyuiBody {
        id: body

        anchors.centerIn: parent
        width: Math.min(parent.width - rootQyuiPanel.t.panelPadding * 2, rootQyuiPanel.t.pageWidth)
        height: Math.min(parent.height - rootQyuiPanel.t.panelPadding * 2, rootQyuiPanel.t.pageHeight)
        shown: rootQyuiPanel.panelOpen
        theme: rootQyuiPanel.theme
        bar: rootQyuiPanel.bar
        schedule: rootQyuiPanel.schedule
        currentPage: rootQyuiPanel.currentPage

        onPageRequested: page => rootQyuiPanel.pageRequested(page)
        onModeToggleRequested: rootQyuiPanel.modeToggleRequested()
        onCloseRequested: rootQyuiPanel.closeRequested()
    }
}
