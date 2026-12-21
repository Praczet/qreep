import QtQuick
import Quickshell
import Quickshell.Io

// Focus: a countdown that keeps popups quiet while it runs. The timer owns the
// clock and remembers it over a restart; the notification service owns the quiet.
// This only joins the two, and says what waited once the quiet is over.
Scope {
    id: rootFocus

    required property QtObject timerService
    required property QtObject notificationService

    // A pause lifts the quiet: a forgotten pause must not eat your messages.
    readonly property bool active: timerService.focus && timerService.running && !timerService.done
    // Quiet can outlast focus (a recording, your own hold), so the summary waits for it.
    property bool owesSummary: false

    onActiveChanged: {
        if (active)
            owesSummary = true;
    }

    Connections {
        target: rootFocus.notificationService

        function onQuietEnded(count, apps) {
            if (rootFocus.owesSummary && count > 0) {
                notifier.command = ["notify-send", "--app-name=Qreep Focus", "--icon=preferences-system-notifications-symbolic", count === 1 ? "1 notification waited" : count + " notifications waited", apps + ". They are in the notification center."];
                notifier.startDetached();
            }
            rootFocus.owesSummary = false;
        }
    }

    Process {
        id: notifier
    }

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-focus"

        function start(duration: string, label: string): string {
            return rootFocus.timerService.startFocus(duration, label);
        }

        function stop(): string {
            return rootFocus.timerService.focus ? rootFocus.timerService.stop() : "no focus running";
        }

        function state(): string {
            return JSON.stringify({
                active: rootFocus.active,
                label: rootFocus.timerService.focus ? rootFocus.timerService.label : "",
                remainingSeconds: rootFocus.timerService.focus ? rootFocus.timerService.remainingSeconds : 0
            });
        }
    }
}
