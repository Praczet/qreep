import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../components" as Components

// Triage as a full-screen page in the journal's family: the wallpaper blurred under a
// scrim, the pieces arriving one after another, and a slow way out. What it shows is
// TriageBody; TriageWindow shows the same body in a normal window.
PanelWindow {
    id: rootTriagePanel

    required property QtObject theme
    required property QtObject service
    required property bool panelOpen
    property bool canUpdate: false
    property real presence: 0

    signal closeRequested
    signal updateRequested
    signal modeToggleRequested

    readonly property QtObject tt: theme.modules.triage

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    // The page blurs the wallpaper itself; the layer must not be blurred again.
    WlrLayershell.namespace: "qreep-triage"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: panelOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: panelOpen ? null : passThrough

    // While it leaves, clicks and the keyboard go to whatever is underneath.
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
            duration: rootTriagePanel.panelOpen ? rootTriagePanel.tt.enterDuration : rootTriagePanel.tt.exitDuration
        }
    }

    // Slots: the five counts, the list, the package, the footer.
    readonly property Components.QreepEntrance entrance: Components.QreepEntrance {
        presence: rootTriagePanel.presence
        leaving: !rootTriagePanel.panelOpen
        slots: 8
    }

    // --- backdrop: the wallpaper, blurred, under a scrim ------------------------------
    FileView {
        id: wallpaperFile

        path: rootTriagePanel.theme.modules.wallpaper.currentWallpaperFile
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
        opacity: rootTriagePanel.entrance.backdrop()
        blurEnabled: true
        blur: 1
        blurMax: 48
        autoPaddingEnabled: false
    }

    Rectangle {
        anchors.fill: parent
        color: rootTriagePanel.tt.scrimColor
        opacity: rootTriagePanel.entrance.backdrop()
    }

    // A click on the empty page closes it; the cards keep their own clicks.
    MouseArea {
        anchors.fill: parent
        onClicked: rootTriagePanel.closeRequested()
    }

    TriageBody {
        id: body

        anchors.fill: parent
        theme: rootTriagePanel.theme
        service: rootTriagePanel.service
        canUpdate: rootTriagePanel.canUpdate
        entrance: rootTriagePanel.entrance

        onCloseRequested: rootTriagePanel.closeRequested()
        onUpdateRequested: rootTriagePanel.updateRequested()
        onModeToggleRequested: rootTriagePanel.modeToggleRequested()
    }
}
