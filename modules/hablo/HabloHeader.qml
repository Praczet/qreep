import QtQuick
import "../../components" as Components

// The top of every task: its name, where you are in it, and the levels. F5 and up
// pick a level too; the panel owns both the keys and what a pick means.
Item {
    id: rootHabloHeader

    required property QtObject theme
    required property string title
    property string status: ""
    // Labels in key order. Empty hides the picker.
    property var levels: []
    property int currentLevel: -1

    signal levelPicked(int index)

    readonly property QtObject st: theme.modules.hablo

    height: st.titleHeight

    Text {
        id: titleText

        anchors.verticalCenter: parent.verticalCenter
        text: rootHabloHeader.title
        color: rootHabloHeader.st.primaryTextColor
        font.pixelSize: rootHabloHeader.st.titlePixelSize
        font.weight: Font.DemiBold
    }

    Text {
        anchors.left: titleText.right
        anchors.leftMargin: rootHabloHeader.st.sectionSpacing
        anchors.baseline: titleText.baseline
        text: rootHabloHeader.status
        color: rootHabloHeader.st.faintTextColor
        font.pixelSize: rootHabloHeader.st.metaPixelSize
    }

    Components.QySegmented {
        visible: rootHabloHeader.levels.length > 0
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        tokens: rootHabloHeader.theme.modules.qyuiLook
        options: rootHabloHeader.levels
        current: rootHabloHeader.levels[rootHabloHeader.currentLevel] || ""
        onPicked: option => rootHabloHeader.levelPicked(rootHabloHeader.levels.indexOf(option))
    }
}
