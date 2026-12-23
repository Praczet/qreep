import QtQuick
import Quickshell
import "../../components" as Components

// schedule.json, one card per task. It owns nothing: every change goes through
// the Schedule module's updateTask / addTask / removeTask, which check it and
// write the file; the module then reloads it like any hand edit. The cards read
// the file back, so what you see is what is saved.
Item {
    id: rootQyuiSchedulePage

    required property QtObject theme
    required property QtObject entrance
    property var schedule: null
    readonly property QtObject t: theme.modules.qyuiLook

    // Task ids from the file, in file order. Specs are read per card, fresh,
    // so their arrays stay plain arrays.
    readonly property var taskIds: specs().map(spec => String(spec.id))
    property string message: ""
    property string confirmDelete: ""
    property bool adding: false
    // Next-run times are relative to now, so now has to move.
    property date now: new Date()

    function specs() {
        if (!schedule)
            return [];
        const payload = JSON.parse(schedule.configText);

        return Array.isArray(payload.tasks) ? payload.tasks.filter(spec => spec && typeof spec === "object") : [];
    }

    function specFor(id) {
        return specs().find(spec => String(spec.id) === id) || ({});
    }

    function apply(id, changes) {
        message = schedule.updateTask(id, changes);
    }

    function when(date) {
        return Qt.formatDateTime(date, "ddd HH:mm");
    }

    function statusOf(id) {
        const task = schedule ? schedule.task(id) : null;

        if (!task)
            return "not loaded: see the problem above";
        const parts = [task.enabled ? task.step : "off"];

        if (task.lastDoneAt.length > 0)
            parts.push("last " + when(new Date(task.lastDoneAt)));
        if (task.enabled)
            parts.push("next " + when(schedule.nextRunAt(task, now)));
        if (task.timedOut)
            parts.push("gate timed out");
        if (task.lastError.length > 0)
            parts.push(task.lastError);
        return parts.join("  ·  ");
    }

    Timer {
        interval: 30000
        repeat: true
        running: true
        onTriggered: rootQyuiSchedulePage.now = new Date()
    }

    Item {
        id: header

        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
        }
        height: rootQyuiSchedulePage.t.headerHeight
        opacity: rootQyuiSchedulePage.entrance.shown(0)

        Row {
            anchors {
                right: parent.right
                verticalCenter: parent.verticalCenter
            }
            spacing: 8

            Components.QyButton {
                tokens: rootQyuiSchedulePage.t
                icon: "󰐕"
                text: "New task"
                checked: rootQyuiSchedulePage.adding
                enabled: rootQyuiSchedulePage.schedule !== null && rootQyuiSchedulePage.schedule.configReadable
                onClicked: rootQyuiSchedulePage.adding = !rootQyuiSchedulePage.adding
            }

            Components.QyButton {
                tokens: rootQyuiSchedulePage.t
                icon: "󰈮"
                text: "Open schedule.json"
                enabled: rootQyuiSchedulePage.schedule !== null
                onClicked: Quickshell.execDetached(rootQyuiSchedulePage.t.editCommand.concat([rootQyuiSchedulePage.schedule.configPath]))
            }
        }
    }

    // The file's own problems first, then whatever the last edit was refused for.
    Rectangle {
        id: banner

        readonly property string text: [rootQyuiSchedulePage.schedule ? rootQyuiSchedulePage.schedule.configError : "Schedule module is not running", rootQyuiSchedulePage.message].filter(part => part.length > 0).join("\n")

        anchors {
            left: parent.left
            right: parent.right
            top: header.bottom
            topMargin: visible ? rootQyuiSchedulePage.t.sectionSpacing : 0
        }
        height: visible ? bannerText.implicitHeight + 16 : 0
        visible: text.length > 0
        radius: rootQyuiSchedulePage.t.controlRadius
        color: rootQyuiSchedulePage.t.bannerColor
        border.width: 1
        border.color: rootQyuiSchedulePage.t.errorColor

        Text {
            id: bannerText

            anchors {
                left: parent.left
                right: parent.right
                verticalCenter: parent.verticalCenter
                margins: 10
            }
            text: banner.text
            wrapMode: Text.Wrap
            color: rootQyuiSchedulePage.t.primaryTextColor
            font.pixelSize: rootQyuiSchedulePage.t.bodyPixelSize
        }
    }

    Flickable {
        anchors {
            left: parent.left
            right: parent.right
            top: banner.bottom
            bottom: parent.bottom
            topMargin: rootQyuiSchedulePage.t.sectionSpacing
        }
        opacity: rootQyuiSchedulePage.entrance.shown(1)
        transform: Translate {
            y: rootQyuiSchedulePage.entrance.rise(1)
        }
        clip: true
        contentHeight: cards.height
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: cards

            width: parent.width
            spacing: rootQyuiSchedulePage.t.sectionSpacing

            // New task: an id, a time and the one thing it does. The rest is
            // edited on its card once it exists.
            Rectangle {
                id: newCard

                function create() {
                    const argv = doAction.argvOf(doAction.fieldText);

                    if (!argv) {
                        rootQyuiSchedulePage.message = "do needs a JSON array of strings, like [\"notify-send\", \"Lunch\"]";
                        return;
                    }
                    const action = {};

                    action[doAction.kind] = argv;
                    rootQyuiSchedulePage.message = rootQyuiSchedulePage.schedule.addTask({
                        id: newId.currentText.trim(),
                        at: newAt.currentText.trim(),
                        do: action
                    });
                    if (rootQyuiSchedulePage.message.length === 0)
                        rootQyuiSchedulePage.adding = false;
                }

                width: cards.width
                height: visible ? newColumn.height + rootQyuiSchedulePage.t.schedulePadding * 2 : 0
                visible: rootQyuiSchedulePage.adding
                radius: rootQyuiSchedulePage.t.columnRadius
                color: rootQyuiSchedulePage.t.cardColor
                border.width: 1
                border.color: rootQyuiSchedulePage.t.accentColor

                Column {
                    id: newColumn

                    x: rootQyuiSchedulePage.t.schedulePadding
                    y: rootQyuiSchedulePage.t.schedulePadding
                    width: parent.width - rootQyuiSchedulePage.t.schedulePadding * 2
                    spacing: 8

                    Row {
                        spacing: 8

                        Components.QyTextField {
                            id: newId

                            width: 200
                            tokens: rootQyuiSchedulePage.t
                            placeholder: "id, e.g. lunch"
                            invalid: currentText.length > 0 && !/^[a-z0-9][a-z0-9-]*$/.test(currentText.trim())
                        }

                        Components.QyTextField {
                            id: newAt

                            width: 90
                            tokens: rootQyuiSchedulePage.t
                            placeholder: "13:00"
                            invalid: currentText.length > 0 && rootQyuiSchedulePage.schedule.minutesOf(currentText.trim()) < 0
                        }

                        Components.QyButton {
                            tokens: rootQyuiSchedulePage.t
                            icon: "󰄬"
                            text: "Create"
                            onClicked: newCard.create()
                        }

                        Components.QyButton {
                            tokens: rootQyuiSchedulePage.t
                            text: "Cancel"
                            onClicked: rootQyuiSchedulePage.adding = false
                        }
                    }

                    // Only `do` here; it holds the draft until Create.
                    // Enter here saves nothing: there is no task yet. It only
                    // keeps the draft open; Create reads what is typed.
                    QyuiScheduleAction {
                        id: doAction

                        width: newColumn.width
                        tokens: rootQyuiSchedulePage.t
                        label: "Do"
                        about: "The change itself"
                        mandatory: true
                        draftKind: "exec"
                        onSaveRequested: action => draftKind = action.exec !== undefined ? "exec" : "ipc"
                    }
                }
            }

            Repeater {
                model: rootQyuiSchedulePage.taskIds

                Rectangle {
                    id: card

                    required property string modelData
                    readonly property var spec: rootQyuiSchedulePage.specFor(modelData)
                    readonly property var task: rootQyuiSchedulePage.schedule ? rootQyuiSchedulePage.schedule.task(modelData) : null
                    readonly property bool taskOn: spec.enabled !== false

                    width: cards.width
                    height: cardColumn.height + rootQyuiSchedulePage.t.schedulePadding * 2
                    radius: rootQyuiSchedulePage.t.columnRadius
                    color: rootQyuiSchedulePage.t.cardColor
                    border.width: 1
                    border.color: rootQyuiSchedulePage.t.borderColor

                    Column {
                        id: cardColumn

                        x: rootQyuiSchedulePage.t.schedulePadding
                        y: rootQyuiSchedulePage.t.schedulePadding
                        width: parent.width - rootQyuiSchedulePage.t.schedulePadding * 2
                        spacing: 8

                        Item {
                            width: parent.width
                            height: rootQyuiSchedulePage.t.buttonHeight

                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 10

                                Components.QySwitch {
                                    anchors.verticalCenter: parent.verticalCenter
                                    tokens: rootQyuiSchedulePage.t
                                    checked: card.taskOn
                                    // On is the default, so on removes the field.
                                    onToggled: rootQyuiSchedulePage.apply(card.modelData, { enabled: card.taskOn ? false : undefined })
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: card.modelData
                                    color: card.taskOn ? rootQyuiSchedulePage.t.primaryTextColor : rootQyuiSchedulePage.t.secondaryTextColor
                                    font.pixelSize: rootQyuiSchedulePage.t.headingPixelSize + 3
                                    font.weight: Font.DemiBold
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: String(card.spec.group || "").length > 0
                                    text: "group " + String(card.spec.group || "")
                                    color: rootQyuiSchedulePage.t.secondaryTextColor
                                    font.pixelSize: rootQyuiSchedulePage.t.metaPixelSize
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: rootQyuiSchedulePage.statusOf(card.modelData)
                                    color: rootQyuiSchedulePage.t.secondaryTextColor
                                    font.pixelSize: rootQyuiSchedulePage.t.metaPixelSize
                                }
                            }

                            Row {
                                anchors {
                                    right: parent.right
                                    verticalCenter: parent.verticalCenter
                                }
                                spacing: 6

                                // Runs it now, on or off. It really does the thing.
                                Components.QyButton {
                                    tokens: rootQyuiSchedulePage.t
                                    icon: "󰐊"
                                    text: "Run now"
                                    enabled: card.task !== null && !card.task.busy
                                    onClicked: rootQyuiSchedulePage.message = card.task.start(new Date().toISOString()).indexOf("already") >= 0 ? card.task.id + " is already running" : ""
                                }

                                Components.QyButton {
                                    tokens: rootQyuiSchedulePage.t
                                    icon: "󰈿"
                                    text: "Allow"
                                    // Only means something while the gate waits.
                                    visible: card.task !== null && card.task.step === "can"
                                    onClicked: card.task.allow()
                                }

                                Components.QyButton {
                                    tokens: rootQyuiSchedulePage.t
                                    icon: "󰆴"
                                    text: rootQyuiSchedulePage.confirmDelete === card.modelData ? "Really delete?" : "Delete"
                                    checked: rootQyuiSchedulePage.confirmDelete === card.modelData
                                    onClicked: {
                                        if (rootQyuiSchedulePage.confirmDelete === card.modelData) {
                                            rootQyuiSchedulePage.confirmDelete = "";
                                            rootQyuiSchedulePage.message = rootQyuiSchedulePage.schedule.removeTask(card.modelData);
                                        } else {
                                            rootQyuiSchedulePage.confirmDelete = card.modelData;
                                        }
                                    }
                                }
                            }
                        }

                        Row {
                            spacing: 10

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: rootQyuiSchedulePage.t.scheduleLabelWidth
                                text: "Time"
                                color: rootQyuiSchedulePage.t.primaryTextColor
                                font.pixelSize: rootQyuiSchedulePage.t.bodyPixelSize
                            }

                            Components.QyTextField {
                                id: atField

                                anchors.verticalCenter: parent.verticalCenter
                                width: 90
                                tokens: rootQyuiSchedulePage.t
                                text: String(card.spec.at || "")
                                invalid: rootQyuiSchedulePage.schedule.minutesOf(currentText.trim()) < 0
                                onCommitted: text => rootQyuiSchedulePage.apply(card.modelData, { at: text.trim() })
                            }

                            Item {
                                width: 24
                                height: 1
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Gate timeout"
                                color: card.spec.onShould ? rootQyuiSchedulePage.t.primaryTextColor : rootQyuiSchedulePage.t.secondaryTextColor
                                font.pixelSize: rootQyuiSchedulePage.t.bodyPixelSize
                            }

                            Components.QyStepper {
                                anchors.verticalCenter: parent.verticalCenter
                                tokens: rootQyuiSchedulePage.t
                                value: Number(card.spec.canTimeoutSeconds) || rootQyuiSchedulePage.schedule.defaultCanTimeoutSeconds
                                minimum: 10
                                maximum: 600
                                step: 10
                                onStepped: value => rootQyuiSchedulePage.apply(card.modelData, { canTimeoutSeconds: value })
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: card.spec.onShould ? "s" : "s  (only with Before)"
                                color: rootQyuiSchedulePage.t.secondaryTextColor
                                font.pixelSize: rootQyuiSchedulePage.t.metaPixelSize
                            }
                        }

                        QyuiScheduleAction {
                            width: cardColumn.width
                            tokens: rootQyuiSchedulePage.t
                            label: "Before"
                            about: "onShould, opens the gate"
                            action: card.spec.onShould
                            onSaveRequested: action => rootQyuiSchedulePage.apply(card.modelData, { onShould: action })
                            onRemoveRequested: rootQyuiSchedulePage.apply(card.modelData, { onShould: undefined })
                        }

                        QyuiScheduleAction {
                            width: cardColumn.width
                            tokens: rootQyuiSchedulePage.t
                            label: "Do"
                            about: "do, the change"
                            mandatory: true
                            action: card.spec.do
                            onSaveRequested: action => rootQyuiSchedulePage.apply(card.modelData, { do: action })
                        }

                        QyuiScheduleAction {
                            width: cardColumn.width
                            tokens: rootQyuiSchedulePage.t
                            label: "After"
                            about: "onDone, not waited for"
                            action: card.spec.onDone
                            onSaveRequested: action => rootQyuiSchedulePage.apply(card.modelData, { onDone: action })
                            onRemoveRequested: rootQyuiSchedulePage.apply(card.modelData, { onDone: undefined })
                        }
                    }
                }
            }
        }
    }
}
