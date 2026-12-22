import QtQuick
import Quickshell
import Quickshell.Io

// The calendar page's controller: whether it is open, and the page itself, made when
// it opens and dropped once it has finished leaving.
Scope {
    id: rootCalendar

    required property QtObject theme
    required property QtObject events
    property var screen: null
    property var weatherSource: null
    property bool open: false

    onOpenChanged: {
        if (!open)
            closeTimer.restart();
    }

    function toggle(): void {
        open = !open;
    }

    IpcHandler {
        target: "qreep-calendar-page"

        function toggle(): void {
            rootCalendar.toggle();
        }

        function showMe(): void {
            rootCalendar.open = true;
        }

        function hideMe(): void {
            rootCalendar.open = false;
        }
    }

    Timer {
        id: closeTimer

        interval: rootCalendar.theme.modules.bar.calendar.pageExitDuration + 40
    }

    LazyLoader {
        active: rootCalendar.open || closeTimer.running

        CalendarPage {
            theme: rootCalendar.theme
            events: rootCalendar.events
            screen: rootCalendar.screen
            weatherSource: rootCalendar.weatherSource
            open: rootCalendar.open

            onCloseRequested: rootCalendar.open = false
        }
    }
}
