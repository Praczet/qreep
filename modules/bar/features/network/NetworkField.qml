import QtQuick

// One line of input with an optional label before it. `secret` hides what is typed.
// Unlike QyTextField it keeps nothing and commits nothing: passwords pass through here.
Row {
    id: rootNetworkField

    required property QtObject theme
    property string label: ""
    property string placeholder: ""
    property bool secret: false
    property alias value: input.text
    readonly property QtObject nt: theme.modules.bar.network
    readonly property QtObject tokens: theme.modules.qyuiLook

    signal accepted

    function focusField() {
        input.forceActiveFocus();
    }

    width: parent ? parent.width : 0
    height: tokens.buttonHeight
    spacing: 8

    Text {
        id: labelText

        width: rootNetworkField.nt.fieldLabelWidth
        visible: rootNetworkField.label.length > 0
        anchors.verticalCenter: parent.verticalCenter
        text: rootNetworkField.label
        color: rootNetworkField.nt.secondaryTextColor
        font.pixelSize: rootNetworkField.nt.bodyPixelSize
    }

    Rectangle {
        width: parent.width - (labelText.visible ? labelText.width + parent.spacing : 0)
        height: parent.height
        radius: rootNetworkField.tokens.controlRadius
        color: rootNetworkField.tokens.controlColor
        border.width: 1
        border.color: input.activeFocus ? rootNetworkField.tokens.accentColor : rootNetworkField.tokens.borderColor

        TextInput {
            id: input

            anchors {
                fill: parent
                leftMargin: rootNetworkField.tokens.buttonPadding
                rightMargin: rootNetworkField.tokens.buttonPadding
            }
            verticalAlignment: TextInput.AlignVCenter
            activeFocusOnTab: true
            echoMode: rootNetworkField.secret ? TextInput.Password : TextInput.Normal
            inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
            selectByMouse: true
            color: rootNetworkField.nt.primaryTextColor
            selectionColor: rootNetworkField.tokens.selectedColor
            font.pixelSize: rootNetworkField.nt.bodyPixelSize
            clip: true
            onAccepted: rootNetworkField.accepted()
        }

        Text {
            anchors.fill: input
            visible: input.text.length === 0 && !input.activeFocus
            text: rootNetworkField.placeholder
            color: rootNetworkField.nt.faintTextColor
            font.pixelSize: rootNetworkField.nt.bodyPixelSize
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
        }
    }
}
