import QtQuick
import QtQuick.Layouts
import "../../components" as Components

// What the timer page shows: the ring, one card under it, and the keys. With no timer
// the card is the form and the ring previews it; with one, the card is its controls.
//
// No Quickshell in here, so it can be drawn without the shell.
Item {
    id: rootTimerBody

    required property QtObject tt
    required property QtObject service
    required property Components.QreepEntrance entrance
    required property bool open

    property bool countdown: true
    // Not a binding: a start closes the page, and the card must not change shape
    // while it leaves.
    property bool setup: !service.hasState
    property date now: new Date()

    readonly property bool byClock: finishAtInput.text.trim().length > 0
    // Seconds the form would count down, or -1 when it cannot be read.
    readonly property int plannedSeconds: byClock ? secondsUntil(service.parseFinishAt(finishAtInput.text), now) : service.parseDuration(durationInput.text)

    signal closeRequested

    onOpenChanged: {
        if (open)
            begin();
    }

    Connections {
        target: rootTimerBody.service

        function onHasStateChanged() {
            Qt.callLater(rootTimerBody.syncCard);
        }
    }

    Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: rootTimerBody.open && rootTimerBody.setup
        onTriggered: rootTimerBody.now = new Date()
    }

    Column {
        anchors.centerIn: parent
        spacing: rootTimerBody.tt.pageGap

        TimerRing {
            anchors.horizontalCenter: parent.horizontalCenter
            opacity: rootTimerBody.entrance.shown(0)
            scale: rootTimerBody.entrance.scale(0)
            transform: Translate {
                y: rootTimerBody.entrance.rise(0)
            }

            tt: rootTimerBody.tt
            active: !rootTimerBody.setup
            tone: rootTimerBody.service.done ? rootTimerBody.tt.doneColor : rootTimerBody.tt.accentColor
            countingUp: !rootTimerBody.setup && !rootTimerBody.service.isCountdown
            elapsedSeconds: rootTimerBody.service.elapsedSeconds
            progress: rootTimerBody.setup ? 0 : rootTimerBody.service.progress
            timeText: !rootTimerBody.setup ? rootTimerBody.service.displayText : !rootTimerBody.countdown ? "00:00" : rootTimerBody.plannedSeconds > 0 ? rootTimerBody.service.formatSeconds(rootTimerBody.plannedSeconds) : "--:--"
            label: rootTimerBody.setup ? "" : rootTimerBody.service.labelText
            caption: rootTimerBody.captionText()
        }

        Rectangle {
            id: card

            anchors.horizontalCenter: parent.horizontalCenter
            opacity: rootTimerBody.entrance.shown(1)
            scale: rootTimerBody.entrance.scale(1)
            transform: Translate {
                y: rootTimerBody.entrance.rise(1)
            }

            width: rootTimerBody.tt.cardWidth
            height: cardContent.implicitHeight + rootTimerBody.tt.padding * 2
            radius: rootTimerBody.tt.radius
            color: rootTimerBody.tt.cardColor
            border.width: 1
            border.color: rootTimerBody.tt.borderColor

            // A click on the card is not a click on the empty page.
            MouseArea {
                anchors.fill: parent
            }

            ColumnLayout {
                id: cardContent

                x: rootTimerBody.tt.padding
                y: rootTimerBody.tt.padding
                width: parent.width - rootTimerBody.tt.padding * 2
                spacing: rootTimerBody.tt.gap

                // --- the form ---------------------------------------------------------
                RowLayout {
                    visible: rootTimerBody.setup
                    Layout.alignment: Qt.AlignHCenter
                    Layout.bottomMargin: 6
                    spacing: rootTimerBody.tt.gap

                    TimerPill {
                        tt: rootTimerBody.tt
                        label: "Countdown"
                        active: rootTimerBody.countdown
                        onClicked: {
                            rootTimerBody.countdown = true;
                            rootTimerBody.focusStart();
                        }
                    }

                    TimerPill {
                        tt: rootTimerBody.tt
                        label: "Count up"
                        active: !rootTimerBody.countdown
                        onClicked: {
                            rootTimerBody.countdown = false;
                            rootTimerBody.focusStart();
                        }
                    }
                }

                RowLayout {
                    visible: rootTimerBody.setup && rootTimerBody.countdown
                    Layout.fillWidth: true
                    spacing: 8

                    Repeater {
                        model: ["5m", "10m", "25m", "45m"]

                        TimerPill {
                            required property string modelData

                            tt: rootTimerBody.tt
                            label: modelData
                            active: !rootTimerBody.byClock && durationInput.text === modelData
                            onClicked: {
                                // A finish time wins over a duration, so it has to go.
                                finishAtInput.text = "";
                                durationInput.text = modelData;
                                durationInput.focusInput();
                            }
                        }
                    }

                    TimerTextField {
                        id: durationInput

                        Layout.fillWidth: true
                        tt: rootTimerBody.tt
                        text: "25m"
                        placeholder: "1h30m"
                        opacity: rootTimerBody.byClock ? 0.4 : 1
                        onAccepted: rootTimerBody.start()
                    }
                }

                TimerTextField {
                    id: finishAtInput

                    visible: rootTimerBody.setup && rootTimerBody.countdown
                    Layout.fillWidth: true
                    tt: rootTimerBody.tt
                    placeholder: "or finish at, like 15:03"
                    onAccepted: rootTimerBody.start()
                }

                TimerTextField {
                    id: labelInput

                    visible: rootTimerBody.setup
                    Layout.fillWidth: true
                    tt: rootTimerBody.tt
                    placeholder: "what for"
                    onAccepted: rootTimerBody.start()
                }

                // --- a timer that exists ------------------------------------------------
                RowLayout {
                    visible: !rootTimerBody.setup
                    Layout.alignment: Qt.AlignHCenter
                    spacing: rootTimerBody.tt.gap

                    TimerPill {
                        tt: rootTimerBody.tt
                        filled: true
                        label: rootTimerBody.service.done ? "Again" : rootTimerBody.service.running ? "Pause" : "Resume"
                        onClicked: {
                            if (rootTimerBody.service.done)
                                rootTimerBody.service.startCountdown(rootTimerBody.service.durationSeconds + "s", rootTimerBody.service.label);
                            else
                                rootTimerBody.service.toggleRunning();
                        }
                    }

                    TimerPill {
                        tt: rootTimerBody.tt
                        label: "Stop"
                        tone: rootTimerBody.tt.errorTextColor
                        onClicked: rootTimerBody.service.stop()
                    }

                    // The old one runs on until the new one starts.
                    TimerPill {
                        tt: rootTimerBody.tt
                        label: "Replace"
                        onClicked: {
                            rootTimerBody.setup = true;
                            rootTimerBody.focusStart();
                        }
                    }
                }

                Text {
                    visible: text.length > 0
                    Layout.fillWidth: true
                    text: rootTimerBody.service.lastError
                    textFormat: Text.PlainText
                    color: rootTimerBody.tt.errorTextColor
                    font.pixelSize: rootTimerBody.tt.bodyPixelSize
                    wrapMode: Text.Wrap
                    horizontalAlignment: Text.AlignHCenter
                }

                RowLayout {
                    Layout.fillWidth: rootTimerBody.setup
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 6
                    visible: rootTimerBody.setup || (rootTimerBody.service.isCountdown && !rootTimerBody.service.done)
                    spacing: 8

                    // Counting up never ends, so there is nothing to announce.
                    Text {
                        visible: notifyPill.visible
                        text: "When done"
                        color: rootTimerBody.tt.dimColor
                        font.pixelSize: rootTimerBody.tt.bodyPixelSize
                    }

                    TimerPill {
                        id: notifyPill

                        visible: !rootTimerBody.setup || rootTimerBody.countdown
                        tt: rootTimerBody.tt
                        label: "Notification"
                        active: rootTimerBody.service.notificationMode === "notify"
                        onClicked: rootTimerBody.service.setNotificationMode("notify")
                    }

                    TimerPill {
                        visible: notifyPill.visible
                        tt: rootTimerBody.tt
                        label: "OSD"
                        active: rootTimerBody.service.notificationMode === "osd"
                        onClicked: rootTimerBody.service.setNotificationMode("osd")
                    }

                    Item {
                        visible: rootTimerBody.setup
                        Layout.fillWidth: true
                    }

                    TimerPill {
                        visible: rootTimerBody.setup
                        tt: rootTimerBody.tt
                        filled: true
                        label: "Start"
                        onClicked: rootTimerBody.start()
                    }
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            opacity: rootTimerBody.entrance.shown(2)
            text: rootTimerBody.setup ? "Enter start   Tab next   Esc" : rootTimerBody.service.done ? "Tab next   Esc" : "Space " + (rootTimerBody.service.running ? "pause" : "resume") + "   Tab next   Esc"
            color: rootTimerBody.tt.dimColor
            font.pixelSize: rootTimerBody.tt.captionPixelSize
        }
    }

    // A text field takes its own spaces first, so this only fires outside one.
    Shortcut {
        sequence: "Space"
        enabled: rootTimerBody.open
        onActivated: rootTimerBody.service.toggleRunning()
    }

    Shortcut {
        sequence: "Escape"
        enabled: rootTimerBody.open
        onActivated: rootTimerBody.closeRequested()
    }

    function begin() {
        setup = !service.hasState;
        focusStart();
    }

    function syncCard() {
        if (open)
            begin();
    }

    function focusStart() {
        if (!setup)
            rootTimerBody.forceActiveFocus();
        else if (countdown)
            durationInput.focusInput();
        else
            labelInput.focusInput();
    }

    function start() {
        if (!countdown)
            service.startTimer(labelInput.text);
        else if (byClock)
            service.startCountdownUntil(finishAtInput.text, labelInput.text);
        else
            service.startCountdown(durationInput.text, labelInput.text);
    }

    function secondsUntil(target, from) {
        return target > 0 ? Math.max(1, Math.ceil((target - from.getTime()) / 1000)) : -1;
    }

    function clockAfter(seconds, from) {
        return Qt.formatTime(new Date(from.getTime() + seconds * 1000), "HH:mm");
    }

    function captionText() {
        if (setup) {
            if (!countdown)
                return "counts up until you stop it";
            return plannedSeconds > 0 ? "would end at " + clockAfter(plannedSeconds, now) : byClock ? "a time, like 15:03" : "a duration, like 25m";
        }
        if (service.done)
            return "time's up";
        if (!service.running)
            return "paused";
        return service.isCountdown ? "ends at " + Qt.formatTime(new Date(service.targetAt), "HH:mm") : "counting up";
    }
}
