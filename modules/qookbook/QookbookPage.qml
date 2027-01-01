import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../components"

// The full-screen page, like the book shelf: the wallpaper blurred under a scrim.
PanelWindow {
    id: rootQookbookPage

    required property QtObject st
    required property QtObject service
    required property string wallpaperPath
    required property bool panelOpen
    // By my heart or By my mind lies over it and has the keyboard.
    property bool covered: false
    property real presence: 0
    readonly property alias body: body

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    // The page blurs the wallpaper itself; the layer must not be blurred again.
    WlrLayershell.namespace: "qreep-qookbook"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: panelOpen && !covered ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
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
            duration: rootQookbookPage.panelOpen ? rootQookbookPage.st.enterDuration : rootQookbookPage.st.exitDuration
        }
    }

    // Slots: the numbers, the shelves, the recipe, the footer.
    QreepEntrance {
        id: entrance

        slots: 4
        presence: rootQookbookPage.presence
        leaving: !rootQookbookPage.panelOpen
    }

    FileView {
        id: wallpaperFile

        path: rootQookbookPage.wallpaperPath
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
        color: rootQookbookPage.st.look.scrimColor
        opacity: entrance.backdrop()
    }

    QookbookBody {
        id: body

        anchors.fill: parent
        opacity: rootQookbookPage.panelOpen ? 1 : rootQookbookPage.presence
        st: rootQookbookPage.st
        service: rootQookbookPage.service
        entrance: entrance
    }
}
