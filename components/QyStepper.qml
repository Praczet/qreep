import QtQuick

// A small whole number with minus and plus. Reports the wanted value; the owner sets it.
Row {
    id: rootQyStepper

    required property QtObject tokens
    property int value: 0
    property int minimum: 0
    property int maximum: 100
    property int step: 1

    signal stepped(int value)

    spacing: 6

    QyButton {
        anchors.verticalCenter: parent.verticalCenter
        tokens: rootQyStepper.tokens
        icon: "−"
        enabled: rootQyStepper.value > rootQyStepper.minimum
        onClicked: rootQyStepper.stepped(Math.max(rootQyStepper.minimum, rootQyStepper.value - rootQyStepper.step))
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: rootQyStepper.tokens.stepperValueWidth
        horizontalAlignment: Text.AlignHCenter
        text: rootQyStepper.value
        color: rootQyStepper.tokens.primaryTextColor
        font.pixelSize: rootQyStepper.tokens.bodyPixelSize
    }

    QyButton {
        anchors.verticalCenter: parent.verticalCenter
        tokens: rootQyStepper.tokens
        icon: "+"
        enabled: rootQyStepper.value < rootQyStepper.maximum
        onClicked: rootQyStepper.stepped(Math.min(rootQyStepper.maximum, rootQyStepper.value + rootQyStepper.step))
    }
}
