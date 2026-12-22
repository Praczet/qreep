import QtQuick

// One package in the list: its name, its decision as a small badge, and the versions
// when it is an update (or where it came from otherwise).
Item {
    id: rootTriageCard

    required property QtObject tt
    required property var itemData
    property bool selected: false

    signal clicked
    signal inspectRequested

    readonly property string decision: itemData.latestDecision ? String(itemData.latestDecision.kind || "") : ""
    readonly property bool hasVersions: String(itemData.oldVersion || "").length > 0 || String(itemData.newVersion || "").length > 0

    width: ListView.view ? ListView.view.width : 320
    height: tt.rowHeight

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            rootTriageCard.clicked();
            if (mouse.modifiers & Qt.ControlModifier)
                rootTriageCard.inspectRequested();
        }
        onDoubleClicked: rootTriageCard.inspectRequested()
    }

    // The decision, as a dot: filled when decided, a ring when not.
    Rectangle {
        id: dot

        anchors.verticalCenter: parent.verticalCenter
        x: 14
        width: 9
        height: 9
        radius: 4.5
        color: rootTriageCard.decision.length > 0 ? rootTriageCard.tt.decisionColor(rootTriageCard.decision) : "transparent"
        border.width: 1.5
        border.color: rootTriageCard.tt.decisionColor(rootTriageCard.decision)
    }

    Text {
        id: name

        anchors.verticalCenter: parent.verticalCenter
        anchors.left: dot.right
        anchors.leftMargin: 12
        width: Math.min(implicitWidth, parent.width - side.width - 60)
        text: rootTriageCard.itemData.package || ""
        textFormat: Text.PlainText
        color: rootTriageCard.tt.textColor
        font.pixelSize: rootTriageCard.tt.bodyPixelSize
        font.weight: rootTriageCard.selected ? Font.DemiBold : Font.Normal
        elide: Text.ElideRight
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: name.right
        anchors.leftMargin: 10
        visible: rootTriageCard.decision.length > 0
        text: rootTriageCard.tt.decisionLabel(rootTriageCard.decision)
        color: rootTriageCard.tt.decisionColor(rootTriageCard.decision)
        font.pixelSize: rootTriageCard.tt.smallPixelSize - 1
    }

    Text {
        id: side

        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: 14
        text: rootTriageCard.hasVersions ? String(rootTriageCard.itemData.oldVersion || "") + "  →  " + String(rootTriageCard.itemData.newVersion || "") : ""
        textFormat: Text.PlainText
        color: rootTriageCard.tt.faintColor
        font.pixelSize: rootTriageCard.tt.smallPixelSize - 1
        font.family: "monospace"
    }
}
