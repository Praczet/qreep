import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../components" as Components

// The city as a full-screen page: the wallpaper blurred under a scrim, the pieces
// arriving one after another. What it shows is CityBody.
PanelWindow {
    id: rootCityPanel

    required property QtObject theme
    required property QtObject service
    required property bool panelOpen
    property real presence: 0

    readonly property QtObject ct: theme.modules.city

    signal closeRequested
    signal modeToggleRequested
    signal lookToggleRequested

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    // The page blurs the wallpaper itself; the layer must not be blurred again.
    WlrLayershell.namespace: "qreep-city"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: panelOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: panelOpen ? null : passThrough

    // While it leaves, clicks and the keyboard go to whatever is underneath.
    Region {
        id: passThrough
    }

    onPanelOpenChanged: presence = panelOpen ? 1 : 0
    // The first frame is empty on purpose, or there is nothing to fade from.
    Component.onCompleted: Qt.callLater(() => presence = panelOpen ? 1 : 0)

    Behavior on presence {
        NumberAnimation {
            duration: rootCityPanel.panelOpen ? rootCityPanel.ct.enterDuration : rootCityPanel.ct.exitDuration
        }
    }

    // Slots: the heading, the air, today, the sky, the screens, the footer.
    readonly property Components.QreepEntrance entrance: Components.QreepEntrance {
        presence: rootCityPanel.presence
        leaving: !rootCityPanel.panelOpen
        slots: 6
    }

    FileView {
        id: wallpaperFile

        path: rootCityPanel.theme.modules.wallpaper.currentWallpaperFile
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
        opacity: rootCityPanel.entrance.backdrop()
        blurEnabled: true
        blur: 1
        blurMax: 48
        autoPaddingEnabled: false
    }

    Rectangle {
        anchors.fill: parent
        color: rootCityPanel.ct.scrimColor
        opacity: rootCityPanel.entrance.backdrop()
    }

    // A click on the empty page closes it; the cards keep their own clicks.
    MouseArea {
        anchors.fill: parent
        onClicked: rootCityPanel.closeRequested()
    }

    CityBody {
        anchors.fill: parent
        ct: rootCityPanel.ct
        service: rootCityPanel.service
        entrance: rootCityPanel.entrance

        onCloseRequested: rootCityPanel.closeRequested()
        onModeToggleRequested: rootCityPanel.modeToggleRequested()
        onLookToggleRequested: rootCityPanel.lookToggleRequested()
    }
}
