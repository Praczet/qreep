import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Stay awake: tells the compositor not to idle while somebody asks, so
// hypridle neither dims, locks, nor suspends. Two holders: "you" (by hand,
// optionally until a time) and "record" (a running recording).
//
// Nothing is saved. A restarted shell forgets the hold, on purpose: a
// forgotten "stay awake" is how laptops cook in bags.
Scope {
    id: rootAwake

    required property QtObject theme
    // The inhibitor needs a mapped surface to hang off. The bar is always
    // mapped; shell.qml passes it in and it may briefly be null on a rebuild.
    property var window: null
    property bool recording: false

    property bool manual: false
    // Epoch ms; 0 means "until turned off".
    property real manualUntil: 0
    // How long a timed hold was asked for; the tooltip's line drains against it.
    property int manualSeconds: 0
    property real now: Date.now()

    readonly property bool active: manual || recording
    readonly property var holders: (manual ? ["you"] : []).concat(recording ? ["record"] : [])
    readonly property int remainingSeconds: manual && manualUntil > 0 ? Math.max(0, Math.ceil((manualUntil - now) / 1000)) : 0
    readonly property real remainingFraction: manualSeconds > 0 ? Math.min(1, remainingSeconds / manualSeconds) : 0
    readonly property string remainingText: remainingSeconds > 0 ? formatSeconds(remainingSeconds) : ""

    signal acknowledged

    IdleInhibitor {
        window: rootAwake.window
        enabled: rootAwake.active && rootAwake.window !== null
    }

    Timer {
        interval: 1000
        repeat: true
        running: rootAwake.manual && rootAwake.manualUntil > 0
        triggeredOnStart: true

        onTriggered: {
            rootAwake.now = Date.now();
            if (rootAwake.now >= rootAwake.manualUntil)
                rootAwake.stop();
        }
    }

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-awake"

        function start(): string {
            return rootAwake.start();
        }

        function startFor(duration: string): string {
            return rootAwake.startFor(duration);
        }

        function stop(): string {
            return rootAwake.stop();
        }

        function toggle(): string {
            return rootAwake.toggle();
        }

        function state(): string {
            return "active=" + rootAwake.active
                + " holders=" + rootAwake.holders.join(",")
                + " remaining=" + rootAwake.remainingSeconds;
        }
    }

    function start(): string {
        manual = true;
        manualUntil = 0;
        acknowledged();
        return "awake until stopped";
    }

    function startFor(duration): string {
        const seconds = parseDuration(duration);

        if (seconds <= 0)
            return "bad duration: " + duration + " (try 30m, 1h, 1h30m, 90s)";

        manual = true;
        now = Date.now();
        manualSeconds = seconds;
        manualUntil = now + seconds * 1000;
        acknowledged();
        return "awake for " + formatSeconds(seconds);
    }

    function stop(): string {
        if (!manual)
            return recording ? "not held by you; the recording holds it" : "not awake";

        manual = false;
        manualUntil = 0;
        acknowledged();
        return recording ? "released; the recording still holds it" : "released";
    }

    function toggle(): string {
        return manual ? stop() : start();
    }

    // "1h30m", "45m", "90s", "2h"; a bare number is minutes.
    function parseDuration(value) {
        const text = String(value || "").trim().toLowerCase();

        if (/^\d+$/.test(text))
            return Number(text) * 60;

        const match = /^(?:(\d+)h)?(?:(\d+)m)?(?:(\d+)s)?$/.exec(text);

        if (!match || text.length === 0)
            return 0;
        return (Number(match[1] || 0) * 3600) + (Number(match[2] || 0) * 60) + Number(match[3] || 0);
    }

    function formatSeconds(total) {
        const hours = Math.floor(total / 3600);
        const minutes = Math.floor((total % 3600) / 60);
        const seconds = total % 60;

        if (hours > 0)
            return hours + "h" + (minutes > 0 ? String(minutes).padStart(2, "0") + "m" : "");
        if (minutes > 0)
            return minutes + "m";
        return seconds + "s";
    }
}
