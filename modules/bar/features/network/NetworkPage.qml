import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../../../components" as Components

// Network as a full-screen page, like Triage: the wallpaper blurred under a scrim,
// and the cards straight on it.
PanelWindow {
    id: rootNetworkPage

    required property QtObject theme
    required property QtObject service
    required property bool panelOpen
    property string section: "wifi"
    property real presence: 0
    readonly property QtObject nt: theme.modules.bar.network

    signal closeRequested
    signal modeToggleRequested
    signal sectionRequested(string section)

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    // The page blurs the wallpaper itself; the layer must not be blurred again.
    WlrLayershell.namespace: "qreep-network"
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
            duration: rootNetworkPage.panelOpen ? rootNetworkPage.nt.enterDuration : rootNetworkPage.nt.exitDuration
        }
    }

    // Slots: the headlines, the list, the chosen one, the footer.
    readonly property Components.QreepEntrance entrance: Components.QreepEntrance {
        presence: rootNetworkPage.presence
        leaving: !rootNetworkPage.panelOpen
        slots: 4
    }

    FileView {
        id: wallpaperFile

        path: rootNetworkPage.theme.modules.wallpaper.currentWallpaperFile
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
        opacity: rootNetworkPage.entrance.backdrop()
        blurEnabled: true
        blur: 1
        blurMax: 48
        autoPaddingEnabled: false
    }

    Rectangle {
        anchors.fill: parent
        color: rootNetworkPage.nt.scrimColor
        opacity: rootNetworkPage.entrance.backdrop()
    }

    // A click beside the page closes it; a click in it, even on nothing, does not.
    MouseArea {
        anchors.fill: parent
        onClicked: rootNetworkPage.closeRequested()
    }

    MouseArea {
        anchors.fill: body
    }

    NetworkBody {
        id: body

        anchors.centerIn: parent
        width: Math.min(parent.width - rootNetworkPage.nt.windowPadding * 2, rootNetworkPage.nt.pageWidth)
        height: Math.min(parent.height - rootNetworkPage.nt.windowPadding * 2, rootNetworkPage.nt.pageHeight)
        theme: rootNetworkPage.theme
        service: rootNetworkPage.service
        section: rootNetworkPage.section
        windowed: false
        entrance: rootNetworkPage.entrance

        onSectionRequested: section => rootNetworkPage.sectionRequested(section)
        onModeToggleRequested: rootNetworkPage.modeToggleRequested()
        onCloseRequested: rootNetworkPage.closeRequested()
    }
}
