import QtQuick

// One line of text on the timer page. Enter reports `accepted`.
Rectangle {
    id: rootTimerTextField

    required property QtObject tt
    property alias text: input.text
    property string placeholder: ""

    signal accepted

    implicitHeight: tt.controlHeight
    radius: height / 2
    color: tt.fieldColor
    border.width: input.activeFocus ? 2 : 1
    border.color: input.activeFocus ? tt.accentColor : tt.borderColor

    TextInput {
        id: input

        anchors {
            fill: parent
            leftMargin: 18
            rightMargin: 18
        }
        activeFocusOnTab: true
        selectByMouse: true
        clip: true
        color: rootTimerTextField.tt.textColor
        selectionColor: rootTimerTextField.tt.accentColor
        selectedTextColor: rootTimerTextField.tt.onAccentColor
        font.pixelSize: rootTimerTextField.tt.bodyPixelSize
        verticalAlignment: TextInput.AlignVCenter

        Keys.onReturnPressed: rootTimerTextField.accepted()
        Keys.onEnterPressed: rootTimerTextField.accepted()
    }

    Text {
        anchors.fill: input
        visible: input.text.length === 0
        text: rootTimerTextField.placeholder
        color: rootTimerTextField.tt.faintColor
        font: input.font
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
    }

    // Selected, so typing replaces what is there.
    function focusInput() {
        input.forceActiveFocus();
        input.selectAll();
    }
}
