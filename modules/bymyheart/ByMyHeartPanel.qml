import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../components"

// The full-screen page, like Triage: the wallpaper blurred under a scrim, the text
// straight on it. A click beside it does nothing: you may be in the middle of a line.
PanelWindow {
    id: rootByMyHeartPanel

    required property QtObject theme
    property bool panelOpen: true
    required property QtObject st
    required property QtObject service
    required property QtObject lector
    property string speed: "100"
    property bool coded: false
    property real presence: 0

    signal closeRequested
    signal openRequested(var option)
    signal speedPicked(string speed)
    signal codedPicked(bool coded)
    signal mapRequested(var place)

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    // The page blurs the wallpaper itself; the layer must not be blurred again.
    WlrLayershell.namespace: "qreep-bymyheart"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: panelOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: panelOpen ? null : passThrough

    Component.onCompleted: presence = Qt.binding(() => panelOpen ? 1 : 0)

    Behavior on presence {
        NumberAnimation {
            duration: rootByMyHeartPanel.panelOpen ? rootByMyHeartPanel.st.enterDuration : rootByMyHeartPanel.st.exitDuration
        }
    }

    // While it leaves, clicks and the keyboard go to whatever is underneath.
    Region {
        id: passThrough
    }

    FileView {
        id: wallpaperFile

        path: rootByMyHeartPanel.theme.modules.wallpaper.currentWallpaperFile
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
        color: rootByMyHeartPanel.st.look.scrimColor
        opacity: entrance.backdrop()
    }

    QreepEntrance {
        id: entrance

        slots: 3
        presence: rootByMyHeartPanel.presence
        leaving: !rootByMyHeartPanel.panelOpen
    }

    // The whole screen turns the drum, not only the text. Lists on the page take theirs first.
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => body.scroll(event.angleDelta.y, event.pixelDelta.y !== 0)
    }

    ByMyHeartBody {
        id: body

        anchors.centerIn: parent
        width: Math.min(parent.width - rootByMyHeartPanel.st.pageMargin * 2, rootByMyHeartPanel.st.pageWidth)
        height: Math.min(parent.height - rootByMyHeartPanel.st.pageMargin * 2, rootByMyHeartPanel.st.pageHeight)
        st: rootByMyHeartPanel.st
        service: rootByMyHeartPanel.service
        lector: rootByMyHeartPanel.lector
        speed: rootByMyHeartPanel.speed
        coded: rootByMyHeartPanel.coded
        entrance: entrance

        onCloseRequested: rootByMyHeartPanel.closeRequested()
        onOpenRequested: option => rootByMyHeartPanel.openRequested(option)
        onSpeedPicked: speed => rootByMyHeartPanel.speedPicked(speed)
        onCodedPicked: coded => rootByMyHeartPanel.codedPicked(coded)
        onMapRequested: place => rootByMyHeartPanel.mapRequested(place)
    }
}
