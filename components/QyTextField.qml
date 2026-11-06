import QtQuick

// One line of text. Shows `text` until you type; Enter or leaving the field
// reports the result through `committed`, and Escape puts `text` back. The
// owner decides whether to keep it. `invalid` paints the border as an error.
Rectangle {
    id: rootQyTextField

    required property QtObject tokens
    property string text: ""
    property string placeholder: ""
    property bool invalid: false
    property bool monospace: false
    readonly property alias currentText: input.text
    readonly property alias editing: input.activeFocus

    signal committed(string text)

    function focusField() {
        input.forceActiveFocus();
        input.selectAll();
    }

    implicitWidth: 160
    implicitHeight: tokens.buttonHeight
    radius: tokens.controlRadius
    color: tokens.controlColor
    border.width: 1
    border.color: invalid ? tokens.errorColor : (input.activeFocus ? tokens.accentColor : tokens.borderColor)

    // Follows `text` from outside, except while you are typing over it.
    onTextChanged: {
        if (!input.activeFocus)
            input.text = text;
    }

    TextInput {
        id: input

        anchors {
            left: parent.left
            right: parent.right
            leftMargin: rootQyTextField.tokens.buttonPadding
            rightMargin: rootQyTextField.tokens.buttonPadding
            verticalCenter: parent.verticalCenter
        }
        text: rootQyTextField.text
        clip: true
        // Not typing: show the start of a long command, not its tail.
        autoScroll: activeFocus
        selectByMouse: true
        color: rootQyTextField.tokens.primaryTextColor
        selectionColor: rootQyTextField.tokens.selectedColor
        font.pixelSize: rootQyTextField.tokens.bodyPixelSize
        font.family: rootQyTextField.monospace ? rootQyTextField.tokens.monoFontFamily : Qt.application.font.family

        onEditingFinished: {
            if (text !== rootQyTextField.text)
                rootQyTextField.committed(text);
        }

        // Escape belongs to the field while typing, not to the window's close shortcut.
        Keys.onShortcutOverride: event => event.accepted = event.key === Qt.Key_Escape

        Keys.onEscapePressed: event => {
            text = rootQyTextField.text;
            focus = false;
            event.accepted = true;
        }
    }

    Text {
        anchors.fill: input
        visible: input.text.length === 0 && !input.activeFocus
        text: rootQyTextField.placeholder
        color: rootQyTextField.tokens.secondaryTextColor
        font: input.font
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
    }
}
