import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../components" as Components

// Fast Password as a full-screen page in Triage's family: the wallpaper blurred under a
// scrim, the pieces arriving one after another. What it shows is FastPasswordBody.
PanelWindow {
    id: rootFastPasswordPanel

    required property QtObject theme
    required property QtObject service
    required property bool panelOpen
    property real presence: 0

    signal closeRequested
    signal entryActivated(int index)

    readonly property QtObject ft: theme.modules.fastPassword

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    // The page blurs the wallpaper itself; the layer must not be blurred again.
    WlrLayershell.namespace: "qreep-fast-password-page"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: panelOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: panelOpen ? null : passThrough

    // While it leaves, clicks and the keyboard go to whatever is underneath, so the
    // password can be pasted right away.
    Region {
        id: passThrough
    }

    // The first frame is empty on purpose, or there is nothing to fade from.
    Component.onCompleted: {
        body.focusSearch();
        Qt.callLater(() => presence = panelOpen ? 1 : 0);
    }

    onPanelOpenChanged: {
        presence = panelOpen ? 1 : 0;
        if (panelOpen)
            body.focusSearch();
    }

    Behavior on presence {
        NumberAnimation {
            duration: rootFastPasswordPanel.panelOpen ? rootFastPasswordPanel.ft.enterDuration : rootFastPasswordPanel.ft.exitDuration
        }
    }

    // Slots: the counts, the list, the note, the footer.
    readonly property Components.QreepEntrance entrance: Components.QreepEntrance {
        presence: rootFastPasswordPanel.presence
        leaving: !rootFastPasswordPanel.panelOpen
        slots: 7
    }

    // --- backdrop: the wallpaper, blurred, under a scrim ------------------------------
    FileView {
        id: wallpaperFile

        path: rootFastPasswordPanel.theme.modules.wallpaper.currentWallpaperFile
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
        opacity: rootFastPasswordPanel.entrance.backdrop()
        blurEnabled: true
        blur: 1
        blurMax: 48
        autoPaddingEnabled: false
    }

    Rectangle {
        anchors.fill: parent
        color: rootFastPasswordPanel.ft.scrimColor
        opacity: rootFastPasswordPanel.entrance.backdrop()
    }

    // A click on the empty page closes it; the cards keep their own clicks.
    MouseArea {
        anchors.fill: parent
        onClicked: rootFastPasswordPanel.closeRequested()
    }

    FastPasswordBody {
        id: body

        anchors.fill: parent
        theme: rootFastPasswordPanel.theme
        service: rootFastPasswordPanel.service
        entrance: rootFastPasswordPanel.entrance

        onCloseRequested: rootFastPasswordPanel.closeRequested()
        onEntryActivated: index => rootFastPasswordPanel.entryActivated(index)
    }
}
