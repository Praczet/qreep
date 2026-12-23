import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Q-Hablo as a full-screen page, like Triage and QyUI: the wallpaper blurred under a
// scrim, the game straight on it. A click beside it does nothing: it would throw
// away a round. Escape closes.
PanelWindow {
    id: rootHabloPage

    required property QtObject theme
    property bool panelOpen: true
    readonly property alias slot: slot
    readonly property QtObject st: theme.modules.hablo
    readonly property QtObject look: theme.modules.qyuiLook
    property real presence: 0

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    // The page blurs the wallpaper itself; the layer must not be blurred again.
    WlrLayershell.namespace: "qreep-hablo"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: panelOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: panelOpen ? null : passThrough

    Component.onCompleted: presence = Qt.binding(() => panelOpen ? 1 : 0)

    Behavior on presence {
        NumberAnimation {
            duration: rootHabloPage.panelOpen ? rootHabloPage.st.arriveDuration : rootHabloPage.look.exitDuration
            easing.type: Easing.OutCubic
        }
    }

    // While it leaves, clicks and the keyboard go to whatever is underneath.
    Region {
        id: passThrough
    }

    FileView {
        id: wallpaperFile

        path: rootHabloPage.theme.modules.wallpaper.currentWallpaperFile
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
        opacity: rootHabloPage.presence
        blurEnabled: true
        blur: 1
        blurMax: 48
        autoPaddingEnabled: false
    }

    Rectangle {
        anchors.fill: parent
        color: rootHabloPage.look.scrimColor
        opacity: rootHabloPage.presence
    }

    Item {
        id: slot

        anchors.centerIn: parent
        anchors.verticalCenterOffset: (1 - rootHabloPage.presence) * 40
        width: Math.min(parent.width - rootHabloPage.st.panelPadding * 2, rootHabloPage.st.pageWidth)
        height: Math.min(parent.height - rootHabloPage.st.panelPadding * 2, rootHabloPage.st.pageHeight)
        opacity: rootHabloPage.presence
    }
}
