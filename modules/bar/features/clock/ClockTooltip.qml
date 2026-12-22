import QtQuick

// The clock pill's hover card: the date in words and the week; today as a line of
// hours with each event a block on it and a mark for now; the next event in words;
// what is left of today; and the personal ("AD") events coming up.
Column {
    id: rootClockTooltip

    required property QtObject ct
    required property QtObject events
    property date now: new Date()
    // What the pill already worked out: the remaining events, the coming personal ones.
    property var remaining: []
    property var upcoming: []

    readonly property int revision: events.revision
    readonly property var today: {
        revision;
        return events.eventsForDate(now);
    }
    readonly property var timed: today.filter(event => !event.allDay && event.start)
    readonly property var next: timed.find(event => startOf(event) > now) || null
    readonly property var current: timed.find(event => startOf(event) <= now && endOf(event) > now) || null
    // The hours the line covers: the working day, stretched to fit the events and now.
    readonly property int firstHour: Math.max(0, Math.min(ct.tooltipDayStart, ...timed.map(event => startOf(event).getHours()), now.getHours()))
    readonly property int lastHour: Math.min(24, Math.max(ct.tooltipDayEnd, ...timed.map(event => Math.ceil(hours(endOf(event)))), now.getHours() + 1))

    spacing: 12
    width: ct.tooltipWidth

    // --- the date -------------------------------------------------------------------------
    Item {
        width: parent.width
        height: dateText.implicitHeight

        Text {
            id: dateText

            text: Qt.formatDate(rootClockTooltip.now, "dddd d MMMM")
            color: rootClockTooltip.ct.tooltipTextColor
            font.pixelSize: rootClockTooltip.ct.tooltipNumberPixelSize
            font.weight: Font.Light
        }

        Text {
            anchors.right: parent.right
            anchors.baseline: dateText.baseline
            text: "week " + rootClockTooltip.isoWeek(rootClockTooltip.now)
            color: rootClockTooltip.ct.tooltipDimColor
            font.pixelSize: rootClockTooltip.ct.tooltipBodyPixelSize
        }
    }

    // --- today, as a line of hours ---------------------------------------------------------
    Item {
        width: parent.width
        height: 40

        Rectangle {
            id: track

            y: 6
            width: parent.width
            height: 14
            radius: 4
            color: rootClockTooltip.ct.tooltipTrackColor
        }

        Repeater {
            model: rootClockTooltip.timed

            Rectangle {
                id: block

                required property var modelData

                readonly property bool over: rootClockTooltip.endOf(modelData) <= rootClockTooltip.now

                x: rootClockTooltip.place(rootClockTooltip.startOf(modelData))
                y: track.y
                width: Math.max(3, rootClockTooltip.place(rootClockTooltip.endOf(modelData)) - x - 1)
                height: track.height
                radius: 4
                color: rootClockTooltip.events.eventColor(modelData, rootClockTooltip.events.isPersonalEvent(modelData) ? rootClockTooltip.ct.tooltipPersonalColor : rootClockTooltip.ct.tooltipEventColor)
                opacity: over ? 0.3 : 0.85
            }
        }

        // Now.
        Rectangle {
            x: rootClockTooltip.place(rootClockTooltip.now) - 1
            y: track.y - 4
            width: 2
            height: track.height + 8
            radius: 1
            color: rootClockTooltip.ct.tooltipTextColor
        }

        Repeater {
            // A label every other hour, from the first even one.
            model: Math.floor((rootClockTooltip.lastHour - rootClockTooltip.firstHour) / 2) + 1

            Text {
                required property int index

                readonly property int hour: rootClockTooltip.firstHour + (rootClockTooltip.firstHour % 2) + index * 2

                visible: hour <= rootClockTooltip.lastHour
                x: Math.max(0, Math.min(parent.width - width, rootClockTooltip.placeHour(hour) - width / 2))
                y: track.y + track.height + 4
                text: hour
                color: rootClockTooltip.ct.tooltipFaintColor
                font.pixelSize: rootClockTooltip.ct.tooltipSmallPixelSize - 1
            }
        }
    }

    // --- now and next ------------------------------------------------------------------------
    Text {
        width: parent.width
        visible: text.length > 0
        text: rootClockTooltip.nowLine()
        textFormat: Text.PlainText
        color: rootClockTooltip.ct.tooltipAccentColor
        font.pixelSize: rootClockTooltip.ct.tooltipBodyPixelSize
        elide: Text.ElideRight
    }

    // --- what is left of today -----------------------------------------------------------------
    Column {
        width: parent.width
        spacing: 4

        Text {
            visible: rootClockTooltip.remaining.length === 0
            text: rootClockTooltip.today.length > 0 ? "Nothing more today." : "Nothing in the calendar today."
            color: rootClockTooltip.ct.tooltipDimColor
            font.pixelSize: rootClockTooltip.ct.tooltipBodyPixelSize
        }

        Repeater {
            model: rootClockTooltip.remaining.slice(0, rootClockTooltip.ct.tooltipShown)

            ClockTooltipEvent {
                required property var modelData

                ct: rootClockTooltip.ct
                width: rootClockTooltip.width
                when: rootClockTooltip.events.eventTimeLabel(modelData)
                title: modelData.title
                dot: rootClockTooltip.events.eventColor(modelData, rootClockTooltip.events.isPersonalEvent(modelData) ? rootClockTooltip.ct.tooltipPersonalColor : rootClockTooltip.ct.tooltipEventColor)
                lit: rootClockTooltip.current !== null && rootClockTooltip.current.id === modelData.id
            }
        }

        Text {
            visible: rootClockTooltip.remaining.length > rootClockTooltip.ct.tooltipShown
            text: "and " + (rootClockTooltip.remaining.length - rootClockTooltip.ct.tooltipShown) + " more"
            color: rootClockTooltip.ct.tooltipFaintColor
            font.pixelSize: rootClockTooltip.ct.tooltipSmallPixelSize + 1
        }
    }

    // --- coming up -----------------------------------------------------------------------------
    Column {
        visible: rootClockTooltip.upcoming.length > 0
        width: parent.width
        spacing: 4

        Text {
            text: "COMING UP"
            color: rootClockTooltip.ct.tooltipFaintColor
            font.pixelSize: rootClockTooltip.ct.tooltipSmallPixelSize - 1
            font.weight: Font.DemiBold
            font.letterSpacing: 1.2
        }

        Repeater {
            model: rootClockTooltip.upcoming

            ClockTooltipEvent {
                required property var modelData

                ct: rootClockTooltip.ct
                width: rootClockTooltip.width
                when: rootClockTooltip.events.eventDateLabel(modelData, rootClockTooltip.now) + (modelData.allDay ? "" : "  " + (modelData.start || ""))
                title: modelData.title
                dot: rootClockTooltip.ct.tooltipPersonalColor
            }
        }
    }

    Text {
        text: "Click: calendar  ·  Right-click: pull events  ·  Middle: seconds"
        color: rootClockTooltip.ct.tooltipFaintColor
        font.pixelSize: rootClockTooltip.ct.tooltipSmallPixelSize
    }

    // --- time -----------------------------------------------------------------------------------
    function startOf(event) {
        return new Date(event.date + "T" + event.start + ":00");
    }

    // An event without an end is drawn as half an hour.
    function endOf(event) {
        return event.end ? new Date(event.date + "T" + event.end + ":00") : new Date(startOf(event).getTime() + 30 * 60000);
    }

    function hours(date) {
        return date.getHours() + date.getMinutes() / 60;
    }

    function placeHour(hour) {
        return width * Math.max(0, Math.min(1, (hour - firstHour) / Math.max(1, lastHour - firstHour)));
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

    function nowLine() {
        if (current) {
            const left = Math.max(1, Math.round((endOf(current) - now) / 60000));
            return "Now: " + current.title + ", " + minutesText(left) + " left";
        }
        if (next) {
            const until = Math.max(1, Math.round((startOf(next) - now) / 60000));
            return "Next: " + next.title + " in " + minutesText(until);
        }
        return "";
    }

    // ISO 8601: the week with the year's first Thursday is week 1.
    function isoWeek(date) {
        const day = new Date(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()));
        const weekday = day.getUTCDay() || 7;

        day.setUTCDate(day.getUTCDate() + 4 - weekday);
        const yearStart = new Date(Date.UTC(day.getUTCFullYear(), 0, 1));
        return Math.ceil(((day - yearStart) / 86400000 + 1) / 7);
    }
}
