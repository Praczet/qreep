import QtQuick

// Cancel, or go ahead: the two answers an action gives while it asks.
Rectangle {
    id: rootPowerChoice

    required property QtObject pt

    property string label
    property bool chosen: false
    property color tone: rootPowerChoice.pt.textColor

    signal picked
    signal hovered

    implicitWidth: choiceLabel.implicitWidth + 32
    implicitHeight: 34
    radius: height / 2
    color: chosen ? Qt.alpha(tone, 0.22) : "transparent"
    border.width: 1
    border.color: chosen ? tone : rootPowerChoice.pt.borderColor

    Behavior on color {
        ColorAnimation {
            duration: 160
        }
    }

    Text {
        id: choiceLabel

        anchors.centerIn: parent
        text: rootPowerChoice.label
        color: rootPowerChoice.chosen ? rootPowerChoice.tone : rootPowerChoice.pt.dimColor
        font.pixelSize: rootPowerChoice.pt.labelPixelSize - 1
        font.weight: rootPowerChoice.chosen ? Font.DemiBold : Font.Normal
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: rootPowerChoice.hovered()
        onClicked: rootPowerChoice.picked()
    }
}
