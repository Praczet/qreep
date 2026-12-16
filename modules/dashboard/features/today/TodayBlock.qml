import QtQuick
import Quickshell
import Quickshell.Io
import "../../../bar/features/clock" as ClockFeature

// What today holds: the rest of today's events, the next personal (AD…) ones,
// tomorrow's first few, a strip of the next seven days with event dots, and how
// the scheduled routines went. It reads the same
// calendar files as the bar clock (through its own EventStore, IPC off) and the
// Schedule config and state files. It writes nothing.
Item {
    id: rootTodayBlock

    required property QtObject theme
    property var config: ({})

    readonly property QtObject dt: theme.modules.dashboard
    readonly property int personalLimit: Number(config.personalLimit ?? 2)
    readonly property int tomorrowLimit: Number(config.tomorrowLimit ?? 3)
    readonly property bool showSchedule: config.showSchedule !== false
    readonly property string scheduleConfigPath: Quickshell.env("HOME") + "/.config/qreep/schedule.json"
    readonly property string scheduleStateDir: Quickshell.env("HOME") + "/.cache/qreep/schedule"

    property date now: new Date()
    property var todayEvents: []
    property var tomorrowEvents: []
    property var personalEvents: []
    property var weekDays: []
    property var tasks: []
    property var taskStates: ({})
    readonly property int indent: Number(config.indent ?? 14)
    readonly property bool showWeek: config.showWeek !== false
    readonly property int weekDots: Number(config.weekDots ?? 4)

    clip: true

    // Every card holds every block type; only the visible one loads the calendar.
    Loader {
        id: storeLoader

        active: rootTodayBlock.visible
        sourceComponent: ClockFeature.EventStore {
            theme: rootTodayBlock.theme
            ipcEnabled: false
            onEventsChanged: rootTodayBlock.rebuild()
        }
        onLoaded: rootTodayBlock.rebuild()
    }

    readonly property QtObject store: storeLoader.item

    Timer {
        interval: 60000
        repeat: true
        running: rootTodayBlock.visible
        onTriggered: {
            rootTodayBlock.now = new Date();
            rootTodayBlock.rebuild();
            stateReader.running = true;
        }
    }

    FileView {
        path: rootTodayBlock.visible && rootTodayBlock.showSchedule ? rootTodayBlock.scheduleConfigPath : ""
        preload: true
        watchChanges: true
        printErrors: false

        onLoaded: rootTodayBlock.loadTasks(text())
        onFileChanged: reload()
    }

    // One small read of every task's state file; each starts with a \x1e marker line.
    Process {
        id: stateReader

        running: rootTodayBlock.visible && rootTodayBlock.showSchedule
        command: ["sh", "-c", "cd \"$1\" 2>/dev/null || exit 0; for f in *.json; do [ -f \"$f\" ] || continue; printf '\\036\\n'; cat \"$f\"; done", "sh", rootTodayBlock.scheduleStateDir]

        stdout: StdioCollector {
            onStreamFinished: rootTodayBlock.loadStates(text)
        }
    }

    function loadTasks(text) {
        try {
            const parsed = JSON.parse(text);
            const list = Array.isArray(parsed.tasks) ? parsed.tasks : [];

            tasks = list.filter(task => task && task.id && task.enabled !== false).map(task => ({
                        id: String(task.id),
                        at: String(task.at || "")
                    })).sort((left, right) => left.at < right.at ? -1 : left.at > right.at ? 1 : 0);
        } catch (problem) {
            tasks = [];
        }
    }

    function loadStates(text) {
        const result = {};

        String(text || "").split("\x1e").forEach(chunk => {
            try {
                const state = JSON.parse(chunk);

                if (state && state.id)
                    result[state.id] = state;
            } catch (problem) {
                // A half-written file; the next minute reads it again.
            }
        });
        taskStates = result;
    }

    function rebuild() {
        if (!store) {
            todayEvents = [];
            tomorrowEvents = [];
            personalEvents = [];
            weekDays = [];
            return;
        }

        const today = store.visibleEventsForToday(now);
        const tomorrowDate = new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1);
        const tomorrow = store.eventsForDate(tomorrowDate);
        const shown = today.concat(tomorrow);
        const personal = store.events.filter(event => store.isPersonalEvent(event) && store.isUpcomingEvent(event, now)).sort(store.compareEvents);
        const shownIds = store.excludedEventIdMap(shown);

        todayEvents = today;
        tomorrowEvents = tomorrow.slice(0, tomorrowLimit);
        personalEvents = personal.filter(event => !shownIds[event.id]).slice(0, personalLimit);

        const days = [];
        for (let offset = 0; offset < 7; offset++) {
            const date = new Date(now.getFullYear(), now.getMonth(), now.getDate() + offset);
            days.push({
                date: date,
                events: store.eventsForDate(date)
            });
        }
        weekDays = days;
    }

    function cleanTitle(title) {
        return String(title || "").replace(/^AD($|[: +])\s*/i, "") || "Untitled";
    }

    function taskLine(task) {
        const state = taskStates[task.id] || {};
        const step = String(state.step || "idle");
        const todayKey = Qt.formatDate(now, "yyyy-MM-dd");
        const doneAt = state.lastDoneAt ? new Date(state.lastDoneAt) : null;

        if (step === "should" || step === "can" || step === "doing")
            return {
                text: step === "can" ? "waiting for a yes" : step,
                busy: true,
                done: false
            };

        if (doneAt && Qt.formatDate(doneAt, "yyyy-MM-dd") === todayKey)
            return {
                text: "done " + Qt.formatTime(doneAt, "HH:mm"),
                busy: false,
                done: true
            };

        if (task.at > Qt.formatTime(now, "HH:mm"))
            return {
                text: "at " + task.at,
                busy: false,
                done: false
            };

        return {
            text: "not run today",
            busy: false,
            done: false
        };
    }

    component SectionLabel: Text {
        color: rootTodayBlock.dt.secondaryTextColor
        font.pixelSize: rootTodayBlock.dt.metaPixelSize
        font.bold: true
        topPadding: 6
    }

    component EventRow: Row {
        id: eventRow

        required property var modelData
        property string lead: ""

        x: rootTodayBlock.indent
        width: parent ? parent.width - rootTodayBlock.indent : 0
        spacing: 10

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 8
            height: 8
            radius: 4
            color: rootTodayBlock.store ? rootTodayBlock.store.eventColor(eventRow.modelData, rootTodayBlock.dt.accentColor) : rootTodayBlock.dt.accentColor
        }

        Text {
            width: 92
            text: eventRow.lead.length > 0 ? eventRow.lead : (rootTodayBlock.store ? rootTodayBlock.store.eventTimeLabel(eventRow.modelData) : "")
            color: rootTodayBlock.dt.secondaryTextColor
            font.pixelSize: rootTodayBlock.dt.bodyPixelSize
            elide: Text.ElideRight
        }

        Text {
            width: eventRow.width - 120
            text: rootTodayBlock.cleanTitle(eventRow.modelData.title)
            color: rootTodayBlock.dt.primaryTextColor
            font.pixelSize: rootTodayBlock.dt.bodyPixelSize + 1
            elide: Text.ElideRight
        }
    }

    Column {
        anchors.fill: parent
        spacing: 6

        Text {
            width: parent.width
            text: Qt.formatDate(rootTodayBlock.now, "dddd d MMMM")
            color: rootTodayBlock.dt.primaryTextColor
            font.pixelSize: 26
            elide: Text.ElideRight
        }

        // Today and the six days after it: weekday, date, one dot per event.
        Row {
            id: weekRow

            visible: rootTodayBlock.showWeek
            x: rootTodayBlock.indent
            width: parent.width - rootTodayBlock.indent
            spacing: 4

            Repeater {
                model: rootTodayBlock.weekDays

                Rectangle {
                    id: dayCell

                    required property var modelData
                    required property int index
                    readonly property bool isToday: index === 0
                    readonly property bool isWeekend: modelData.date.getDay() === 0 || modelData.date.getDay() === 6
                    readonly property int extra: modelData.events.length - rootTodayBlock.weekDots

                    width: (weekRow.width - weekRow.spacing * 6) / 7
                    height: 46
                    radius: 8
                    color: isToday ? rootTodayBlock.theme.primaryContainer : "transparent"

                    Column {
                        anchors.centerIn: parent
                        spacing: 2

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: Qt.formatDate(dayCell.modelData.date, "ddd")
                            color: dayCell.isToday ? rootTodayBlock.theme.on_primary_container : rootTodayBlock.dt.secondaryTextColor
                            opacity: dayCell.isWeekend && !dayCell.isToday ? 0.6 : 1
                            font.pixelSize: rootTodayBlock.dt.metaPixelSize - 1
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: dayCell.modelData.date.getDate()
                            color: dayCell.isToday ? rootTodayBlock.theme.on_primary_container : rootTodayBlock.dt.primaryTextColor
                            font.pixelSize: rootTodayBlock.dt.bodyPixelSize
                            font.bold: dayCell.isToday
                        }

                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            height: 5
                            spacing: 3

                            Repeater {
                                model: dayCell.modelData.events.slice(0, rootTodayBlock.weekDots)

                                Rectangle {
                                    required property var modelData

                                    width: 5
                                    height: 5
                                    radius: 2.5
                                    color: rootTodayBlock.store ? rootTodayBlock.store.eventColor(modelData, rootTodayBlock.dt.accentColor) : rootTodayBlock.dt.accentColor
                                }
                            }

                            Text {
                                visible: dayCell.extra > 0
                                anchors.verticalCenter: parent.verticalCenter
                                text: "+"
                                color: dayCell.isToday ? rootTodayBlock.theme.on_primary_container : rootTodayBlock.dt.secondaryTextColor
                                font.pixelSize: 9
                            }
                        }
                    }
                }
            }
        }

        SectionLabel {
            text: "Still ahead"
        }

        Text {
            visible: rootTodayBlock.todayEvents.length === 0
            x: rootTodayBlock.indent
            text: "Nothing left on the calendar today."
            color: rootTodayBlock.dt.secondaryTextColor
            font.pixelSize: rootTodayBlock.dt.bodyPixelSize
            topPadding: 4
        }

        Repeater {
            model: rootTodayBlock.todayEvents

            EventRow {}
        }

        SectionLabel {
            visible: rootTodayBlock.tomorrowEvents.length > 0
            text: "Tomorrow"
        }

        Repeater {
            model: rootTodayBlock.tomorrowEvents

            EventRow {}
        }

        SectionLabel {
            visible: rootTodayBlock.personalEvents.length > 0
            text: "Next for you"
        }

        Repeater {
            model: rootTodayBlock.personalEvents

            EventRow {
                lead: rootTodayBlock.store ? rootTodayBlock.store.eventDateLabel(modelData, rootTodayBlock.now) : ""
            }
        }

        SectionLabel {
            visible: rootTodayBlock.showSchedule && rootTodayBlock.tasks.length > 0
            text: "Routines"
        }

        Repeater {
            model: rootTodayBlock.showSchedule ? rootTodayBlock.tasks : []

            Row {
                id: taskRow

                required property var modelData
                readonly property var line: {
                    rootTodayBlock.taskStates;
                    rootTodayBlock.now;
                    return rootTodayBlock.taskLine(modelData);
                }

                x: rootTodayBlock.indent
                width: parent.width - rootTodayBlock.indent
                spacing: 10

                Text {
                    width: 18
                    text: taskRow.line.done ? "✓" : taskRow.line.busy ? "…" : "·"
                    color: taskRow.line.done ? rootTodayBlock.dt.accentColor : rootTodayBlock.dt.secondaryTextColor
                    font.pixelSize: rootTodayBlock.dt.bodyPixelSize
                }

                Text {
                    width: 184
                    text: taskRow.modelData.id
                    color: rootTodayBlock.dt.primaryTextColor
                    font.pixelSize: rootTodayBlock.dt.bodyPixelSize
                    elide: Text.ElideRight
                }

                Text {
                    text: taskRow.line.text
                    color: taskRow.line.busy ? rootTodayBlock.dt.accentColor : rootTodayBlock.dt.secondaryTextColor
                    font.pixelSize: rootTodayBlock.dt.bodyPixelSize
                }
            }
        }
    }
}
