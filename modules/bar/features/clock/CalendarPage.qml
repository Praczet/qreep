import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../../../components" as Components
import "../../../dashboard/features/weather" as Weather

// The calendar, on a page of its own: the chosen day as a heading, the month on the
// left, the day on the right, and when the calendars were last pulled. Opens on today.
PanelWindow {
    id: rootCalendarPage

    required property QtObject theme
    required property QtObject events
    required property bool open
    property var weatherSource: null

    readonly property QtObject ct: theme.modules.bar.calendar
    property date now: new Date()
    property date selectedDate: new Date()
    readonly property bool isToday: events.dateKey(selectedDate) === events.dateKey(now)
    readonly property var upcoming: {
        events.revision;
        if (!isToday || !ct.showUpcomingPersonalEvents)
            return [];
        return events.upcomingPersonalEvents(now, ct.upcomingPersonalEventLimit, events.eventsForDate(now));
    }
    property var sync: ({})
    property real presence: 0

    signal closeRequested

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "qreep-calendar"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: open ? null : passThrough

    // While it leaves, clicks and the keyboard go to whatever is underneath.
    Region {
        id: passThrough
    }

    onOpenChanged: {
        presence = open ? 1 : 0;
        if (open && weatherSource)
            weatherSource.refreshIfStale();
    }
    // The first frame is empty on purpose, or there is nothing to fade from.
    Component.onCompleted: Qt.callLater(() => presence = open ? 1 : 0)

    // Linear on purpose: the entrance shapes each piece with its own curve.
    Behavior on presence {
        NumberAnimation {
            duration: rootCalendarPage.open ? rootCalendarPage.ct.pageEnterDuration : rootCalendarPage.ct.pageExitDuration
        }
    }

    // Slots: the heading, the month, the day, the weather, the footer.
    readonly property Components.QreepEntrance entrance: Components.QreepEntrance {
        presence: rootCalendarPage.presence
        leaving: !rootCalendarPage.open
        slots: 5
    }

    Timer {
        interval: 30000
        running: rootCalendarPage.open
        repeat: true
        onTriggered: rootCalendarPage.now = new Date()
    }

    FileView {
        id: syncFile

        path: Quickshell.env("HOME") + "/.cache/qreep/calendar/final.json"
        watchChanges: true
        printErrors: false
        onLoaded: rootCalendarPage.readSync()
        onFileChanged: reload()
    }

    FileView {
        id: wallpaperFile

        path: rootCalendarPage.theme.modules.wallpaper.currentWallpaperFile
        blockLoading: true
        printErrors: false
    }

    Image {
        id: wallpaper

        anchors.fill: parent
        source: wallpaperFile.text().trim().length > 0 ? "file://" + wallpaperFile.text().trim() : ""
        cache: false
        sourceSize.width: 480
        fillMode: Image.PreserveAspectCrop
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: wallpaper
        opacity: rootCalendarPage.entrance.backdrop()
        blurEnabled: true
        blur: 1
        blurMax: 48
        autoPaddingEnabled: false
    }

    Rectangle {
        anchors.fill: parent
        color: rootCalendarPage.ct.pageScrimColor
        opacity: rootCalendarPage.entrance.backdrop()
    }

    MouseArea {
        anchors.fill: parent
        onClicked: rootCalendarPage.closeRequested()
    }

    Column {
        anchors.centerIn: parent
        spacing: 36

        // The chosen day, in words.
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6
            opacity: rootCalendarPage.entrance.shown(0)
            transform: Translate {
                y: -rootCalendarPage.entrance.rise(0) / 2
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDate(rootCalendarPage.selectedDate, "dddd d MMMM")
                color: rootCalendarPage.ct.pageTextColor
                font.pixelSize: rootCalendarPage.ct.pageHeadingPixelSize
                font.weight: Font.Light
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: rootCalendarPage.distanceText() + "  ·  week " + rootCalendarPage.isoWeek(rootCalendarPage.selectedDate)
                color: rootCalendarPage.isToday ? rootCalendarPage.ct.pageAccentColor : rootCalendarPage.ct.pageDimColor
                font.pixelSize: rootCalendarPage.ct.pageBodyPixelSize + 2
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: rootCalendarPage.ct.pageGap

            CalendarMonth {
                ct: rootCalendarPage.ct
                events: rootCalendarPage.events
                selectedDate: rootCalendarPage.selectedDate
                today: rootCalendarPage.now
                width: rootCalendarPage.ct.pageMonthWidth
                height: rootCalendarPage.ct.pageCardHeight
                opacity: rootCalendarPage.entrance.shown(1)
                scale: rootCalendarPage.entrance.scale(1)
                transform: Translate {
                    y: rootCalendarPage.entrance.rise(1)
                }

                onDayChosen: day => rootCalendarPage.selectedDate = day
                onMonthMoved: step => rootCalendarPage.moveMonth(step)

                // Clicks on the card are not clicks on the backdrop.
                MouseArea {
                    anchors.fill: parent
                    z: -1
                }
            }

            CalendarDay {
                ct: rootCalendarPage.ct
                events: rootCalendarPage.events
                selectedDate: rootCalendarPage.selectedDate
                now: rootCalendarPage.now
                upcoming: rootCalendarPage.upcoming
                width: rootCalendarPage.ct.pageDayWidth
                height: rootCalendarPage.ct.pageCardHeight
                opacity: rootCalendarPage.entrance.shown(2)
                scale: rootCalendarPage.entrance.scale(2)
                transform: Translate {
                    y: rootCalendarPage.entrance.rise(2)
                }

                MouseArea {
                    anchors.fill: parent
                    z: -1
                }
            }

            // The weather, with the chosen day marked when it is in the coming week.
            Rectangle {
                visible: rootCalendarPage.weatherSource !== null
                width: rootCalendarPage.ct.pageWeatherWidth
                height: rootCalendarPage.ct.pageCardHeight
                radius: rootCalendarPage.ct.pageRadius
                color: rootCalendarPage.ct.pageCardColor
                border.width: 1
                border.color: rootCalendarPage.ct.pageBorderColor
                clip: true
                opacity: rootCalendarPage.entrance.shown(3)
                scale: rootCalendarPage.entrance.scale(3)
                transform: Translate {
                    y: rootCalendarPage.entrance.rise(3)
                }

                MouseArea {
                    anchors.fill: parent
                }

                Weather.WeatherCard {
                    x: rootCalendarPage.ct.pagePadding
                    y: rootCalendarPage.ct.pagePadding
                    width: parent.width - rootCalendarPage.ct.pagePadding * 2
                    wt: rootCalendarPage.theme.modules.weather
                    payload: rootCalendarPage.weatherSource ? rootCalendarPage.weatherSource.payload : null
                    error: rootCalendarPage.weatherSource ? rootCalendarPage.weatherSource.lastError : ""
                    location: "Weather"
                    latitude: rootCalendarPage.weatherSource ? rootCalendarPage.weatherSource.latitude : 49.61
                    longitude: rootCalendarPage.weatherSource ? rootCalendarPage.weatherSource.longitude : 6.13
                    now: rootCalendarPage.now
                    selectedDate: rootCalendarPage.selectedDate
                    iconSource: name => Quickshell.iconPath(name, "weather-overcast-symbolic")
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            opacity: rootCalendarPage.entrance.shown(4)
            text: rootCalendarPage.syncText()
            textFormat: Text.PlainText
            color: rootCalendarPage.syncTrouble() ? rootCalendarPage.ct.pageWarningColor : rootCalendarPage.ct.pageDimColor
            font.pixelSize: rootCalendarPage.ct.pageBodyPixelSize
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            opacity: rootCalendarPage.entrance.shown(4)
            text: "←→ day   ↑↓ week   PgUp PgDn month   T today   Esc"
            color: rootCalendarPage.ct.pageFaintColor
            font.pixelSize: rootCalendarPage.ct.pageBodyPixelSize - 1
        }
    }

    Shortcut {
        sequence: "Escape"
        onActivated: rootCalendarPage.closeRequested()
    }

    Shortcut {
        sequence: "Left"
        onActivated: rootCalendarPage.moveDays(-1)
    }

    Shortcut {
        sequence: "Right"
        onActivated: rootCalendarPage.moveDays(1)
    }

    Shortcut {
        sequence: "Up"
        onActivated: rootCalendarPage.moveDays(-7)
    }

    Shortcut {
        sequence: "Down"
        onActivated: rootCalendarPage.moveDays(7)
    }

    Shortcut {
        sequence: "PgUp"
        onActivated: rootCalendarPage.moveMonth(-1)
    }

    Shortcut {
        sequence: "PgDown"
        onActivated: rootCalendarPage.moveMonth(1)
    }

    Shortcut {
        sequences: ["T", "Home"]
        onActivated: rootCalendarPage.selectedDate = new Date()
    }

    function moveDays(step) {
        selectedDate = new Date(selectedDate.getFullYear(), selectedDate.getMonth(), selectedDate.getDate() + step);
    }

    // Same day of the month, or the month's last when it is shorter.
    function moveMonth(step) {
        const target = new Date(selectedDate.getFullYear(), selectedDate.getMonth() + step, 1);
        const last = new Date(target.getFullYear(), target.getMonth() + 1, 0).getDate();

        selectedDate = new Date(target.getFullYear(), target.getMonth(), Math.min(selectedDate.getDate(), last));
    }

    function distanceText() {
        const day = 86400000;
        const from = new Date(now.getFullYear(), now.getMonth(), now.getDate());
        const to = new Date(selectedDate.getFullYear(), selectedDate.getMonth(), selectedDate.getDate());
        const days = Math.round((to - from) / day);

        if (days === 0)
            return "today";
        if (days === 1)
            return "tomorrow";
        if (days === -1)
            return "yesterday";
        return days > 0 ? "in " + days + " days" : days * -1 + " days ago";
    }

    // ISO 8601: the week with the year's first Thursday is week 1.
    function isoWeek(date) {
        const day = new Date(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()));
        const weekday = day.getUTCDay() || 7;

        day.setUTCDate(day.getUTCDate() + 4 - weekday);
        const yearStart = new Date(Date.UTC(day.getUTCFullYear(), 0, 1));
        return Math.ceil(((day - yearStart) / 86400000 + 1) / 7);
    }

    function readSync() {
        try {
            sync = JSON.parse(syncFile.text()) || {};
        } catch (error) {
            sync = {};
        }
    }

    function provider(name) {
        const providers = sync && sync.providers ? sync.providers : {};

        return name === "microsoft" ? providers["microsoft-ics"] || providers.microsoft || null : providers[name] || null;
    }

    function agoText(timestamp) {
        const then = new Date(timestamp);

        if (!timestamp || isNaN(then.getTime()))
            return "never";
        const minutes = Math.max(0, Math.round((now - then) / 60000));

        if (minutes < 1)
            return "just now";
        if (minutes < 60)
            return minutes + " min ago";
        if (minutes < 48 * 60)
            return Math.round(minutes / 60) + " h ago";
        return Math.round(minutes / 1440) + " days ago";
    }

    function providerText(label, name) {
        const item = provider(name);

        if (!item)
            return label + " never pulled";
        const state = String(item.state || "unknown");

        return label + " pulled " + agoText(item.finishedAt || sync.finishedAt) + (state === "ok" ? "" : " (" + state + ")");
    }

    function syncTrouble() {
        return ["google", "microsoft"].some(name => {
            const item = provider(name);
            return item && String(item.state) !== "ok";
        });
    }

    function syncText() {
        return providerText("Google", "google") + "   ·   " + providerText("Microsoft", "microsoft");
    }
}
