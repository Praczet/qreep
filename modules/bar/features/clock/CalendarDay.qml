import QtQuick

// The day card of the calendar page: the chosen day as a line of hours, then its
// events, and on today the personal ("AD") events coming up. On today the ones over
// are faded and the one happening now is lit.
// No Quickshell imports, so it can be drawn offscreen.
Rectangle {
    id: rootCalendarDay

    required property QtObject ct
    required property QtObject events
    required property date selectedDate
    required property date now
    property var upcoming: []

    readonly property int revision: events.revision
    readonly property bool isToday: events.dateKey(selectedDate) === events.dateKey(now)
    readonly property var dayEvents: {
        revision;
        return events.eventsForDate(selectedDate);
    }
    readonly property var timed: dayEvents.filter(event => !event.allDay && event.start)
    readonly property int firstHour: Math.max(0, Math.min(ct.pageDayStart, ...timed.map(event => startOf(event).getHours()), isToday ? now.getHours() : 24))
    readonly property int lastHour: Math.min(24, Math.max(ct.pageDayEnd, ...timed.map(event => Math.ceil(hours(endOf(event)))), isToday ? now.getHours() + 1 : 0))

    radius: ct.pageRadius
    color: ct.pageCardColor
    border.width: 1
    border.color: ct.pageBorderColor
    clip: true

    Flickable {
        x: rootCalendarDay.ct.pagePadding
        y: rootCalendarDay.ct.pagePadding
        width: parent.width - rootCalendarDay.ct.pagePadding * 2
        height: parent.height - rootCalendarDay.ct.pagePadding * 2
        contentHeight: body.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: body

            width: parent.width
            spacing: 18

            Text {
                text: rootCalendarDay.dayEvents.length === 0 ? "Nothing in the calendar." : rootCalendarDay.dayEvents.length === 1 ? "One thing" : rootCalendarDay.dayEvents.length + " things"
                color: rootCalendarDay.ct.pageDimColor
                font.pixelSize: rootCalendarDay.ct.pageBodyPixelSize
            }

            // The day as a line of hours.
            Item {
                visible: rootCalendarDay.timed.length > 0
                width: parent.width
                height: 44

                Rectangle {
                    id: track

                    y: 6
                    width: parent.width
                    height: 18
                    radius: 5
                    color: rootCalendarDay.ct.pageTrackColor
                }

                Repeater {
                    model: rootCalendarDay.timed

                    Rectangle {
                        required property var modelData

                        x: rootCalendarDay.place(rootCalendarDay.startOf(modelData))
                        y: track.y
                        width: Math.max(4, rootCalendarDay.place(rootCalendarDay.endOf(modelData)) - x - 1)
                        height: track.height
                        radius: 5
                        color: rootCalendarDay.colorOf(modelData)
                        opacity: rootCalendarDay.over(modelData) ? 0.3 : 0.85
                    }
                }

                Rectangle {
                    visible: rootCalendarDay.isToday
                    x: rootCalendarDay.place(rootCalendarDay.now) - 1
                    y: track.y - 5
                    width: 2
                    height: track.height + 10
                    radius: 1
                    color: rootCalendarDay.ct.pageTextColor
                }

                Repeater {
                    model: Math.floor((rootCalendarDay.lastHour - rootCalendarDay.firstHour) / 2) + 1

                    Text {
                        required property int index

                        readonly property int hour: rootCalendarDay.firstHour + (rootCalendarDay.firstHour % 2) + index * 2

                        visible: hour <= rootCalendarDay.lastHour
                        x: Math.max(0, Math.min(parent.width - width, rootCalendarDay.placeHour(hour) - width / 2))
                        y: track.y + track.height + 5
                        text: hour
                        color: rootCalendarDay.ct.pageFaintColor
                        font.pixelSize: rootCalendarDay.ct.pageSmallPixelSize
                    }
                }
            }

            Column {
                width: parent.width
                spacing: 14

                Repeater {
                    model: rootCalendarDay.dayEvents

                    CalendarDayEvent {
                        required property var modelData

                        ct: rootCalendarDay.ct
                        width: parent.width
                        when: modelData.allDay ? "all day" : modelData.start || "--"
                        until: modelData.allDay ? "" : modelData.end
                        title: modelData.title
                        meta: rootCalendarDay.events.eventMetaLabel(modelData)
                        uni: rootCalendarDay.events.isMicrosoftEvent(modelData)
                        personal: rootCalendarDay.events.isPersonalEvent(modelData)
                        tone: rootCalendarDay.colorOf(modelData)
                        faded: rootCalendarDay.over(modelData)
                        note: rootCalendarDay.nowNote(modelData)
                    }
                }
            }

            Column {
                visible: rootCalendarDay.isToday && rootCalendarDay.upcoming.length > 0
                width: parent.width
                spacing: 10
                topPadding: 8

                Text {
                    text: "COMING UP"
                    color: rootCalendarDay.ct.pageFaintColor
                    font.pixelSize: rootCalendarDay.ct.pageSmallPixelSize
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.4
                }

                Repeater {
                    model: rootCalendarDay.upcoming

                    Row {
                        required property var modelData

                        spacing: 14

                        Text {
                            width: 150
                            text: rootCalendarDay.events.eventDateLabel(parent.modelData, rootCalendarDay.now) + (parent.modelData.allDay ? "" : "  " + (parent.modelData.start || ""))
                            color: rootCalendarDay.ct.pageDimColor
                            font.pixelSize: rootCalendarDay.ct.pageBodyPixelSize - 1
                            font.features: { "tnum": 1 }
                        }

                        Text {
                            text: parent.modelData.title
                            textFormat: Text.PlainText
                            color: rootCalendarDay.ct.pageTextColor
                            font.pixelSize: rootCalendarDay.ct.pageBodyPixelSize
                        }
                    }
                }
            }
        }
    }

    function colorOf(event) {
        return events.eventColor(event, events.isPersonalEvent(event) ? ct.pagePersonalColor : ct.pageEventColor);
    }

    function startOf(event) {
        return new Date(event.date + "T" + event.start + ":00");
    }

    // An event without an end is drawn as half an hour.
    function endOf(event) {
        return event.end ? new Date(event.date + "T" + event.end + ":00") : new Date(startOf(event).getTime() + 30 * 60000);
    }

    function over(event) {
        if (event.allDay || !event.start)
            return events.dateKey(selectedDate) < events.dateKey(now);
        return endOf(event) <= now;
    }

    function hours(date) {
        return date.getHours() + date.getMinutes() / 60;
    }

    function placeHour(hour) {
        return track.width * Math.max(0, Math.min(1, (hour - firstHour) / Math.max(1, lastHour - firstHour)));
    }

    function place(date) {
        return placeHour(hours(date));
    }

    function minutesText(minutes) {
        if (minutes < 60)
            return minutes + " min";
        const h = Math.floor(minutes / 60);
        const m = minutes % 60;
        return h + " h" + (m > 0 ? " " + m + " min" : "");
    }

    // "now, 18 min left" on the one happening, "in 40 min" on the next few hours.
    function nowNote(event) {
        if (!isToday || event.allDay || !event.start)
            return "";
        const start = startOf(event);
        const end = endOf(event);

        if (start <= now && end > now)
            return "now, " + minutesText(Math.max(1, Math.round((end - now) / 60000))) + " left";
        if (start > now && start - now < 3 * 3600000)
            return "in " + minutesText(Math.max(1, Math.round((start - now) / 60000)));
        return "";
    }
}
