import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../components"

// The full-screen page, like bymymind: the wallpaper blurred under a scrim, the diagram
// straight on it.
PanelWindow {
    id: rootByMySoulPanel

    required property QtObject theme
    property bool panelOpen: true
    required property QtObject st
    required property QtObject service
    property bool coded: false
    property real presence: 0

    signal closeRequested
    signal codedPicked(bool coded)
    signal editRequested
    signal mapRequested

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    // The page blurs the wallpaper itself; the layer must not be blurred again.
    WlrLayershell.namespace: "qreep-bymysoul"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: panelOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: panelOpen ? null : passThrough

    Component.onCompleted: presence = Qt.binding(() => panelOpen ? 1 : 0)

    Behavior on presence {
        NumberAnimation {
            duration: rootByMySoulPanel.panelOpen ? rootByMySoulPanel.st.enterDuration : rootByMySoulPanel.st.exitDuration
        }
    }

    // While it leaves, clicks and the keyboard go to whatever is underneath.
    Region {
        id: passThrough
    }

    FileView {
        id: wallpaperFile

        path: rootByMySoulPanel.theme.modules.wallpaper.currentWallpaperFile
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
        opacity: entrance.backdrop()
        blurEnabled: true
        blur: 1
        blurMax: 48
        autoPaddingEnabled: false
    }

    Rectangle {
        anchors.fill: parent
        color: rootByMySoulPanel.st.look.scrimColor
        opacity: entrance.backdrop()
    }

    QreepEntrance {
        id: entrance

        slots: 3
        presence: rootByMySoulPanel.presence
        leaving: !rootByMySoulPanel.panelOpen
    }

    ByMySoulBody {
        anchors.fill: parent
        st: rootByMySoulPanel.st
        service: rootByMySoulPanel.service
        entrance: entrance
        coded: rootByMySoulPanel.coded

        onCloseRequested: rootByMySoulPanel.closeRequested()
        onCodedPicked: coded => rootByMySoulPanel.codedPicked(coded)
        onEditRequested: rootByMySoulPanel.editRequested()
        onMapRequested: rootByMySoulPanel.mapRequested()
    }
}
