import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import "../../components" as Components

// Displays as a full-screen page, like Triage: the wallpaper blurred under a scrim,
// and the cards straight on it.
PanelWindow {
    id: rootDisplaysPanel

    required property QtObject theme
    required property QtObject service
    required property bool panelOpen
    property real presence: 0
    readonly property QtObject t: theme.modules.displays

    signal closeRequested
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
    WlrLayershell.namespace: "qreep-displays"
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
            duration: rootDisplaysPanel.panelOpen ? rootDisplaysPanel.t.enterDuration : rootDisplaysPanel.t.exitDuration
        }
    }

    // Slots: the profiles, the canvas, the details, the footer.
    readonly property Components.QreepEntrance entrance: Components.QreepEntrance {
        presence: rootDisplaysPanel.presence
        leaving: !rootDisplaysPanel.panelOpen
        slots: 4
    }

    Image {
        id: wallpaper

        anchors.fill: parent
        source: body.wallpaperSource
        cache: false
        sourceSize.width: 480
        fillMode: Image.PreserveAspectCrop
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: wallpaper
        opacity: rootDisplaysPanel.entrance.backdrop()
        blurEnabled: true
        blur: 1
        blurMax: 48
        autoPaddingEnabled: false
    }

    Rectangle {
        anchors.fill: parent
        color: rootDisplaysPanel.t.scrimColor
        opacity: rootDisplaysPanel.entrance.backdrop()
    }

    // A click beside the page closes it; a click in it, even on nothing, does not.
    MouseArea {
        anchors.fill: parent
        onClicked: rootDisplaysPanel.closeRequested()
    }

    MouseArea {
        anchors.fill: body
    }

    DisplaysBody {
        id: body

        anchors.centerIn: parent
        width: Math.min(parent.width - rootDisplaysPanel.t.panelPadding * 2, rootDisplaysPanel.t.pageWidth)
        height: Math.min(parent.height - rootDisplaysPanel.t.panelPadding * 2, rootDisplaysPanel.t.pageHeight)
        theme: rootDisplaysPanel.theme
        service: rootDisplaysPanel.service
        windowed: false
        coveredScreen: rootDisplaysPanel.screen ? rootDisplaysPanel.screen.name : ""
        entrance: rootDisplaysPanel.entrance

        onModeToggleRequested: rootDisplaysPanel.modeToggleRequested()
        onCloseRequested: rootDisplaysPanel.closeRequested()
    }
}
