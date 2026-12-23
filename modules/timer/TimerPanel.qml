import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../components" as Components

// The timer as a full-screen page in the journal's family: the wallpaper blurred under a
// scrim, the pieces arriving one after another, and a slow way out. What it shows is
// TimerBody.
PanelWindow {
    id: rootTimerPanel

    required property QtObject theme
    required property QtObject service
    required property bool panelOpen
    property real presence: 0

    readonly property QtObject tt: theme.modules.timer

    signal closeRequested

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    // Not "qreep-timer": Hyprland blurs that one, and the page blurs the wallpaper itself.
    WlrLayershell.namespace: "qreep-timer-page"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: panelOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: panelOpen ? null : passThrough

    // While it leaves, clicks and the keyboard go to whatever is underneath.
    Region {
        id: passThrough
    }

    // The first frame is empty on purpose, or there is nothing to fade from.
    Component.onCompleted: {
        body.begin();
        Qt.callLater(() => presence = panelOpen ? 1 : 0);
    }

    onPanelOpenChanged: presence = panelOpen ? 1 : 0

    Behavior on presence {
        NumberAnimation {
            duration: rootTimerPanel.panelOpen ? rootTimerPanel.tt.enterDuration : rootTimerPanel.tt.exitDuration
        }
    }

    // Slots: the ring, the card, the footer.
    readonly property Components.QreepEntrance entrance: Components.QreepEntrance {
        presence: rootTimerPanel.presence
        leaving: !rootTimerPanel.panelOpen
        slots: 3
    }

    FileView {
        id: wallpaperFile

        path: rootTimerPanel.theme.modules.wallpaper.currentWallpaperFile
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
        opacity: rootTimerPanel.entrance.backdrop()
        blurEnabled: true
        blur: 1
        blurMax: 48
        autoPaddingEnabled: false
    }

    Rectangle {
        anchors.fill: parent
        color: rootTimerPanel.tt.scrimColor
        opacity: rootTimerPanel.entrance.backdrop()
    }

    // A click on the empty page closes it; the card keeps its own clicks.
    MouseArea {
        anchors.fill: parent
        onClicked: rootTimerPanel.closeRequested()
    }

    TimerBody {
        id: body

        anchors.fill: parent
        tt: rootTimerPanel.tt
        service: rootTimerPanel.service
        entrance: rootTimerPanel.entrance
        open: rootTimerPanel.panelOpen

        onCloseRequested: rootTimerPanel.closeRequested()
    }
}
