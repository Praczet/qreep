import QtQuick
import "../../components" as Components

// One schedule action: exec or ipc, and its argv as a JSON array. An empty
// slot shows Add, which asks exec or ipc first and then wants the array.
// Nothing is saved until the array is a non-empty list of strings.
Item {
    id: rootQyuiScheduleAction

    required property QtObject tokens
    required property string label
    required property string about
    // { exec: [...] } or { ipc: [...] }, or undefined for an empty slot.
    property var action: undefined
    // `do` cannot be removed: a task without it is not a task.
    property bool mandatory: false

    // Kind picked for a new action that has no valid array yet.
    property string draftKind: ""
    readonly property string kind: action ? (action.exec !== undefined ? "exec" : "ipc") : draftKind
    readonly property bool shown: action !== undefined || draftKind.length > 0
    readonly property bool fieldValid: argvOf(field.currentText) !== null
    // What is typed now, saved or not. The new-task form reads it on Create.
    readonly property alias fieldText: field.currentText

    signal saveRequested(var action)
    signal removeRequested

    // A JSON array of at least one string, or null.
    function argvOf(text) {
        try {
            const parsed = JSON.parse(text);

            if (Array.isArray(parsed) && parsed.length > 0 && parsed.every(part => typeof part === "string"))
                return parsed;
        } catch (error) {}
        return null;
    }

    function argvText() {
        if (!action)
            return "[]";
        // Through JSON so Qt lists come back as plain arrays; spaced like the file.
        return "[" + JSON.parse(JSON.stringify(action[kind])).map(part => JSON.stringify(part)).join(", ") + "]";
    }

    function save(nextKind, text) {
        const argv = argvOf(text);

        if (!argv)
            return;
        const next = {};

        next[nextKind] = argv;
        draftKind = "";
        saveRequested(next);
    }

    function startDraft(nextKind) {
        draftKind = nextKind;
        field.focusField();
    }

    implicitHeight: tokens.buttonHeight

    Column {
        id: caption

        anchors {
            left: parent.left
            verticalCenter: parent.verticalCenter
        }
        width: rootQyuiScheduleAction.tokens.scheduleLabelWidth

        Text {
            text: rootQyuiScheduleAction.label
            color: rootQyuiScheduleAction.tokens.primaryTextColor
            font.pixelSize: rootQyuiScheduleAction.tokens.bodyPixelSize
        }

        Text {
            width: parent.width
            text: rootQyuiScheduleAction.about
            color: rootQyuiScheduleAction.tokens.secondaryTextColor
            font.pixelSize: rootQyuiScheduleAction.tokens.metaPixelSize
            elide: Text.ElideRight
        }
    }

    // Empty slot: Add, then the choice.
    Row {
        anchors {
            left: caption.right
            leftMargin: 10
            verticalCenter: parent.verticalCenter
        }
        spacing: 6
        visible: !rootQyuiScheduleAction.shown

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "Add as"
            color: rootQyuiScheduleAction.tokens.secondaryTextColor
            font.pixelSize: rootQyuiScheduleAction.tokens.bodyPixelSize
        }

        Components.QyButton {
            tokens: rootQyuiScheduleAction.tokens
            text: "exec"
            onClicked: rootQyuiScheduleAction.startDraft("exec")
        }

        Components.QyButton {
            tokens: rootQyuiScheduleAction.tokens
            text: "ipc"
            onClicked: rootQyuiScheduleAction.startDraft("ipc")
        }
    }

    Row {
        id: editor

        anchors {
            left: caption.right
            leftMargin: 10
            right: parent.right
            verticalCenter: parent.verticalCenter
        }
        spacing: 6
        visible: rootQyuiScheduleAction.shown

        // Switching kind keeps the array; it only changes how it runs.
        Components.QySegmented {
            id: kindPicker

            anchors.verticalCenter: parent.verticalCenter
            tokens: rootQyuiScheduleAction.tokens
            options: ["exec", "ipc"]
            current: rootQyuiScheduleAction.kind
            onPicked: option => {
                if (rootQyuiScheduleAction.action)
                    rootQyuiScheduleAction.save(option, field.currentText);
                else
                    rootQyuiScheduleAction.draftKind = option;
            }
        }

        Components.QyTextField {
            id: field

            anchors.verticalCenter: parent.verticalCenter
            width: editor.width - kindPicker.width - editor.spacing - (removeButton.visible ? removeButton.width + editor.spacing : 0)
            tokens: rootQyuiScheduleAction.tokens
            monospace: true
            text: rootQyuiScheduleAction.argvText()
            placeholder: "[\"notify-send\", \"Lunch\"]"
            invalid: !rootQyuiScheduleAction.fieldValid
            onCommitted: text => rootQyuiScheduleAction.save(rootQyuiScheduleAction.kind, text)
        }

        // A draft is dropped; a saved action is removed from the file.
        Components.QyButton {
            id: removeButton

            anchors.verticalCenter: parent.verticalCenter
            tokens: rootQyuiScheduleAction.tokens
            icon: "󰆴"
            visible: !rootQyuiScheduleAction.mandatory || !rootQyuiScheduleAction.action
            onClicked: {
                if (rootQyuiScheduleAction.action)
                    rootQyuiScheduleAction.removeRequested();
                else
                    rootQyuiScheduleAction.draftKind = "";
            }
        }
    }
}
