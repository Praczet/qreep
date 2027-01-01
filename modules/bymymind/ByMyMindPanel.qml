import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../components"

// The full-screen page, like bymyheart: the wallpaper blurred under a scrim, the map
// straight on it.
PanelWindow {
    id: rootByMyMindPanel

    required property QtObject theme
    property bool panelOpen: true
    required property QtObject st
    required property QtObject service
    property bool numbered: false
    property bool coded: false
    property real presence: 0

    signal closeRequested
    signal numberedPicked(bool numbered)
    signal codedPicked(bool coded)
    signal openRequested(var option)
    signal linked(string target)
    signal backRequested
    signal editRequested
    signal readRequested(var place)

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    // The page blurs the wallpaper itself; the layer must not be blurred again.
    WlrLayershell.namespace: "qreep-bymymind"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: panelOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: panelOpen ? null : passThrough

    Component.onCompleted: presence = Qt.binding(() => panelOpen ? 1 : 0)

    Behavior on presence {
        NumberAnimation {
            duration: rootByMyMindPanel.panelOpen ? rootByMyMindPanel.st.enterDuration : rootByMyMindPanel.st.exitDuration
        }
    }

    // While it leaves, clicks and the keyboard go to whatever is underneath.
    Region {
        id: passThrough
    }

    FileView {
        id: wallpaperFile

        path: rootByMyMindPanel.theme.modules.wallpaper.currentWallpaperFile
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
        color: rootByMyMindPanel.st.look.scrimColor
        opacity: entrance.backdrop()
    }

    QreepEntrance {
        id: entrance

        slots: 3
        presence: rootByMyMindPanel.presence
        leaving: !rootByMyMindPanel.panelOpen
    }

    ByMyMindBody {
        anchors.fill: parent
        st: rootByMyMindPanel.st
        service: rootByMyMindPanel.service
        entrance: entrance
        numbered: rootByMyMindPanel.numbered
        coded: rootByMyMindPanel.coded

        onCloseRequested: rootByMyMindPanel.closeRequested()
        onNumberedPicked: numbered => rootByMyMindPanel.numberedPicked(numbered)
        onCodedPicked: coded => rootByMyMindPanel.codedPicked(coded)
        onOpenRequested: option => rootByMyMindPanel.openRequested(option)
        onLinked: target => rootByMyMindPanel.linked(target)
        onBackRequested: rootByMyMindPanel.backRequested()
        onEditRequested: rootByMyMindPanel.editRequested()
        onReadRequested: place => rootByMyMindPanel.readRequested(place)
    }
}
