import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import "../../../../core" as Core

// A remote for wayvibes-manager. The script owns the processes, the pid files
// and the profile detection; this only asks `status --json` and says start/stop.
// Run through bash on purpose: a stray line above the shebang makes exec refuse
// the script, and an interactive shell hides that by falling back.
QtObject {
    id: rootWayvibesService

    property QtObject log
    property string command: "wayvibes-manager"
    property int refreshInterval: 30000
    // False while the pill is hidden: nobody looks, nobody asks.
    property bool active: true

    property bool known: false
    property string profile: "none"
    property string keyboardDevice: ""
    property bool keyboardRunning: false
    property int keyboardPid: 0
    property bool mouseRunning: false
    property int mousePid: 0
    property string error: ""
    // "start" or "stop" while the script runs, so a second click does not race it.
    property string pendingAction: ""
    property bool pendingRefresh: false

    // Volume per role, whole percent, bound from the theme (settings.json).
    // Qreep owns these; PipeWire ids and pids change on every restart, so
    // nothing but the role is remembered. The stream is found again each time.
    property QtObject config
    property int keyboardVolume: 100
    property int mouseVolume: 100
    // Platen's typewriter is typing instead: the keyboard's stream goes to 0, nothing is saved.
    property bool keyboardMuted: false

    // Each wayvibes process plays through its own PipeWire stream, tagged
    // with its pid. Both are called "wayvibes", so the pid is the only way
    // to tell the keyboard from the mouse. The name is known straight away;
    // properties (and so the pid) only once the tracker below binds the node.
    readonly property var streams: Pipewire.ready ? Pipewire.nodes.values.filter(node => node && node.isStream && node.name === "wayvibes") : []
    readonly property var keyboardNode: streamFor(keyboardPid)
    readonly property var mouseNode: streamFor(mousePid)
    readonly property bool keyboardAdjustable: keyboardNode !== null
    readonly property bool mouseAdjustable: mouseNode !== null

    readonly property bool running: keyboardRunning || mouseRunning
    readonly property bool busy: pendingAction.length > 0

    signal pulseRequested
    // The bar owns the popup; the service only asks for it (IPC, Orbit, KIP).
    signal popupToggleRequested

    readonly property Core.Log fallbackLog: Core.Log {}

    // Binds every wayvibes stream (two, normally): that fills in their pid
    // and makes audio.volume writable.
    readonly property PwObjectTracker streamTracker: PwObjectTracker {
        objects: rootWayvibesService.streams
    }

    // A stream is only writable once bound; set the saved volume the moment it is.
    readonly property Connections keyboardNodeWatch: Connections {
        target: rootWayvibesService.keyboardNode
        ignoreUnknownSignals: true

        function onReadyChanged() {
            rootWayvibesService.applyVolume("keyboard");
        }
    }

    readonly property Connections mouseNodeWatch: Connections {
        target: rootWayvibesService.mouseNode
        ignoreUnknownSignals: true

        function onReadyChanged() {
            rootWayvibesService.applyVolume("mouse");
        }
    }

    readonly property Process statusRunner: Process {
        id: statusRunner

        stdout: StdioCollector {
            id: statusStdout

            waitForEnd: true
        }

        stderr: StdioCollector {
            id: statusStderr

            waitForEnd: true
        }

        onExited: (exitCode, exitStatus) => {
            rootWayvibesService.applyStatus(statusStdout.text, statusStderr.text, exitCode);

            if (rootWayvibesService.pendingRefresh) {
                rootWayvibesService.pendingRefresh = false;
                rootWayvibesService.refresh();
            }
        }
    }

    readonly property Process actionRunner: Process {
        id: actionRunner

        stdout: StdioCollector {
            id: actionStdout

            waitForEnd: true
        }

        stderr: StdioCollector {
            id: actionStderr

            waitForEnd: true
        }

        onExited: (exitCode, exitStatus) => {
            const action = rootWayvibesService.pendingAction;
            rootWayvibesService.pendingAction = "";

            if (exitCode !== 0) {
                // The script echoes its complaints to stdout, so look there too.
                const detail = (String(actionStderr.text || "").trim() || String(actionStdout.text || "").trim() || "exit " + exitCode);
                rootWayvibesService.error = rootWayvibesService.command + " " + action + " failed: " + detail;
                rootWayvibesService.warn(rootWayvibesService.error);
            }

            rootWayvibesService.refresh();
        }
    }

    readonly property Timer refreshTimer: Timer {
        interval: rootWayvibesService.refreshInterval
        repeat: true
        running: rootWayvibesService.active
        onTriggered: rootWayvibesService.refresh()
    }

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-wayvibes"

        function toggle(): string {
            return rootWayvibesService.toggle();
        }

        function start(): string {
            return rootWayvibesService.run("start");
        }

        function stop(): string {
            return rootWayvibesService.run("stop");
        }

        function refresh(): void {
            rootWayvibesService.refreshWithPulse();
        }

        function state(): string {
            return rootWayvibesService.stateJson();
        }

        function togglePopup(): void {
            rootWayvibesService.popupToggleRequested();
        }

        // role: keyboard | mouse; percent: 0-100. Saved to settings.json.
        function setVolume(role: string, percent: int): string {
            return rootWayvibesService.saveVolume(role, percent);
        }
    }

    function streamFor(pid) {
        if (pid <= 0)
            return null;

        const match = streams.find(node => node.ready && node.properties && String(node.properties["application.process.id"]) === String(pid));
        return match || null;
    }

    function nodeFor(role) {
        return role === "keyboard" ? keyboardNode : role === "mouse" ? mouseNode : null;
    }

    function savedVolume(role) {
        return role === "keyboard" ? keyboardVolume : mouseVolume;
    }

    function clampPercent(percent) {
        return Math.max(0, Math.min(100, Math.round(Number(percent) || 0)));
    }

    // Live only, nothing saved: for a slider while it is being dragged.
    function previewVolume(role, percent) {
        const node = nodeFor(role);

        if (node && node.ready && node.audio)
            node.audio.volume = clampPercent(percent) / 100;
    }

    function applyVolume(role) {
        previewVolume(role, role === "keyboard" && keyboardMuted ? 0 : savedVolume(role));
    }

    // Saves the value; the theme binding brings it back here and applies it.
    // Default (100) is unset rather than written, so settings.json only holds
    // what differs.
    function saveVolume(role, percent) {
        if (role !== "keyboard" && role !== "mouse")
            return "unknown role: " + role;

        const value = clampPercent(percent);
        const key = "bar.wayvibes." + role + "Volume";

        previewVolume(role, value);

        if (!config)
            return "no config";

        const saved = value === 100 ? config.unset(key) : config.set(key, value);
        return saved ? role + " " + value : "not saved: settings.json is broken";
    }

    // A stream nobody can place means status is behind the processes (just
    // restarted, or started outside Qreep). Ask again, even while hidden: it
    // happens once per new process, not on a timer.
    function noticeStreams() {
        if (streams.some(node => node !== keyboardNode && node !== mouseNode))
            refresh();
    }

    onStreamsChanged: noticeStreams()
    onKeyboardNodeChanged: applyVolume("keyboard")
    onMouseNodeChanged: applyVolume("mouse")
    onKeyboardVolumeChanged: applyVolume("keyboard")
    onKeyboardMutedChanged: applyVolume("keyboard")
    onMouseVolumeChanged: applyVolume("mouse")

    function toggle() {
        return run(running ? "stop" : "start");
    }

    function run(action) {
        if (busy)
            return "busy: " + pendingAction + " still running";

        error = "";
        pendingAction = action;
        pulseRequested();
        actionRunner.running = false;
        actionRunner.command = ["bash", command, action];
        actionRunner.running = true;
        return action;
    }

    function refreshWithPulse() {
        pulseRequested();
        refresh();
    }

    function refresh() {
        if (statusRunner.running) {
            pendingRefresh = true;
            return;
        }

        statusRunner.running = false;
        statusRunner.command = ["bash", command, "status", "--json"];
        statusRunner.running = true;
    }

    function applyStatus(stdoutText, stderrText, exitCode) {
        const output = String(stdoutText || "").trim();

        if (exitCode !== 0 || output.length === 0) {
            const detail = String(stderrText || "").trim();
            applyError(command + " status failed: " + (detail.length > 0 ? detail : "exit " + exitCode));
            return;
        }

        let payload;

        try {
            payload = JSON.parse(output);
        } catch (parseError) {
            applyError("Could not parse " + command + " status JSON: " + parseError);
            return;
        }

        const keyboard = payload && payload.keyboard ? payload.keyboard : {};
        const mouse = payload && payload.mouse ? payload.mouse : {};

        known = true;
        profile = typeof payload.profile === "string" ? payload.profile : "none";
        keyboardDevice = typeof keyboard.device === "string" ? keyboard.device : "";
        keyboardRunning = keyboard.running === true;
        keyboardPid = Number(keyboard.pid) || 0;
        mouseRunning = mouse.running === true;
        mousePid = Number(mouse.pid) || 0;
    }

    function applyError(text) {
        known = false;
        keyboardRunning = false;
        mouseRunning = false;
        keyboardPid = 0;
        mousePid = 0;
        error = text;
        warn(text);
    }

    function stateJson() {
        return JSON.stringify({
            running: running,
            profile: profile,
            keyboard: {
                device: keyboardDevice,
                running: keyboardRunning,
                pid: keyboardPid,
                volume: keyboardVolume,
                stream: keyboardAdjustable
            },
            mouse: {
                running: mouseRunning,
                pid: mousePid,
                volume: mouseVolume,
                stream: mouseAdjustable
            },
            busy: pendingAction,
            error: error
        });
    }

    function warn(text) {
        (log || fallbackLog).warn(String(text));
    }

    // Back after a while hidden: do not show a half-minute-old guess.
    onActiveChanged: {
        if (active)
            refresh();
    }

    Component.onCompleted: {
        if (active)
            refresh();
    }
}
