import QtQuick
import Quickshell
import Quickshell.Wayland

// The full-screen window. Hyprland blurs what is behind it (layer rule on the namespace).
PanelWindow {
    id: rootPlatenPanel

    required property QtObject pt
    required property QtObject service
    required property QtObject templates
    required property QtObject books
    required property QtObject library
    required property bool panelOpen
    property string layerName: "qreep-platen"
    property var extraKeys: null
    property QtObject sounds: null
    readonly property alias desk: desk

    signal closeRequested
    signal interviewRequested(string page)
    signal announced(string title, string message)
    signal draftRequested(string id, string template)
    signal journalRequested
    signal moveRequested
    signal pageRequested(string page, string line)
    signal openRequested(var option, string path)
    signal newNoteRequested(string template)
    signal stepRequested(string direction)

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.namespace: layerName
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: panelOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    PlatenDesk {
        id: desk

        anchors.fill: parent
        focus: true
        pt: rootPlatenPanel.pt
        service: rootPlatenPanel.service
        templates: rootPlatenPanel.templates
        books: rootPlatenPanel.books
        library: rootPlatenPanel.library
        extraKeys: rootPlatenPanel.extraKeys
        sounds: rootPlatenPanel.sounds
        shown: rootPlatenPanel.panelOpen

        onCloseRequested: rootPlatenPanel.closeRequested()
        onInterviewRequested: page => rootPlatenPanel.interviewRequested(page)
        onAnnounced: (title, message) => rootPlatenPanel.announced(title, message)
        onDraftRequested: (id, template) => rootPlatenPanel.draftRequested(id, template)
        onJournalRequested: rootPlatenPanel.journalRequested()
        onMoveRequested: rootPlatenPanel.moveRequested()
        onPageRequested: (page, line) => rootPlatenPanel.pageRequested(page, line)
        onOpenRequested: (option, path) => rootPlatenPanel.openRequested(option, path)
        onNewNoteRequested: template => rootPlatenPanel.newNoteRequested(template)
        onStepRequested: direction => rootPlatenPanel.stepRequested(direction)
    }
}
