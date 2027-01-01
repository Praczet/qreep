import QtQuick

// A diagram to walk in, with its code beside it when you want that: QyDiagramStage and
// QyDiagramCode, as bymysoul shows them and as a diagram opens in bymymind. `c` is its own key.
//
// No Quickshell in here. `st` is what those two need.
Item {
    id: rootQyDiagramDesk

    required property QtObject st
    required property var diagram
    property alias startKey: stage.startKey
    property alias unrolls: stage.unrolls
    property alias covered: stage.covered
    property alias headRoom: stage.headRoom
    property alias margin: stage.margin
    property alias presence: stage.presence
    // The code beside the diagram. The page remembers it.
    property bool coded: false
    readonly property alias stage: stage
    readonly property int current: stage.current
    // What the code takes.
    readonly property real paneRoom: coded && diagram.nodes.length > 0 ? code.width + 60 : 0

    signal codedPicked(bool coded)
    signal went(string key)
    signal dismissed

    // Beside the code, never under it. A layer, because the curves of a Shape ignore `clip`.
    QyDiagramStage {
        id: stage

        x: rootQyDiagramDesk.paneRoom
        width: parent.width - x
        height: parent.height
        layer.enabled: x > 0
        st: rootQyDiagramDesk.st
        diagram: rootQyDiagramDesk.diagram

        onWent: key => rootQyDiagramDesk.went(key)
        onDismissed: rootQyDiagramDesk.dismissed()
    }

    QyDiagramCode {
        id: code

        x: 40
        anchors.verticalCenter: parent.verticalCenter
        height: Math.min(parent.height - stage.headRoom * 2, tall)
        st: rootQyDiagramDesk.st
        most: rootQyDiagramDesk.width * 0.38
        code: rootQyDiagramDesk.diagram.code
        line: rootQyDiagramDesk.diagram.nodes[stage.current]?.line ?? -1
        shown: rootQyDiagramDesk.paneRoom > 0 && stage.presence > 0.5
    }

    // True when the key was one of its own.
    function press(event) {
        if (event.key !== Qt.Key_C)
            return stage.press(event);
        codedPicked(!coded);
        return true;
    }
}
