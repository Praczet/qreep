import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../components" as Components

// The shelf as a full-screen page, like Triage: the wallpaper blurred under a scrim, and
// the shelf's two cards straight on it.
PanelWindow {
    id: rootPlatenShelfPage

    required property QtObject st
    required property QtObject library
    required property string wallpaperPath
    required property bool panelOpen
    // A page it opened lies over it and has the keyboard.
    property bool covered: false
    property real presence: 0
    readonly property alias shelf: shelf

    signal closeRequested

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    // The page blurs the wallpaper itself; the layer must not be blurred again.
    WlrLayershell.namespace: "qreep-books"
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
            duration: rootPlatenShelfPage.panelOpen ? rootPlatenShelfPage.st.enterDuration : rootPlatenShelfPage.st.exitDuration
        }
    }

    // Slots: the numbers, the shelves, the book, the footer.
    readonly property Components.QreepEntrance entrance: Components.QreepEntrance {
        presence: rootPlatenShelfPage.presence
        leaving: !rootPlatenShelfPage.panelOpen
        slots: 4
    }

    FileView {
        id: wallpaperFile

        path: rootPlatenShelfPage.wallpaperPath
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
        opacity: rootPlatenShelfPage.entrance.backdrop()
        blurEnabled: true
        blur: 1
        blurMax: 48
        autoPaddingEnabled: false
    }

    Rectangle {
        anchors.fill: parent
        color: rootPlatenShelfPage.st.scrimColor
        opacity: rootPlatenShelfPage.entrance.backdrop()
    }

    // A click beside the shelf closes the page; a click in it, even on nothing, does not.
    MouseArea {
        anchors.fill: parent
        onClicked: rootPlatenShelfPage.closeRequested()
    }

    Item {
        anchors.centerIn: parent
        width: Math.min(parent.width - rootPlatenShelfPage.st.pageMargin * 2, rootPlatenShelfPage.st.pageWidth)
        height: Math.min(parent.height - rootPlatenShelfPage.st.pageMargin * 2, rootPlatenShelfPage.st.pageHeight)

        MouseArea {
            anchors.fill: parent
        }

        PlatenShelf {
            id: shelf

            anchors.fill: parent
            standalone: true
            modeHint: "Ctrl+Enter: window"
            paged: true
            entrance: rootPlatenShelfPage.entrance
            border.width: 0
            pt: rootPlatenShelfPage.st
            library: rootPlatenShelfPage.library
        }
    }
}
