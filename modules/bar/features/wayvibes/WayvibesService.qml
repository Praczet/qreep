import QtQuick
import Quickshell.Io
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

    readonly property bool running: keyboardRunning || mouseRunning
    readonly property bool busy: pendingAction.length > 0

    signal pulseRequested

    readonly property Core.Log fallbackLog: Core.Log {}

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
    }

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
                pid: keyboardPid
            },
            mouse: {
                running: mouseRunning,
                pid: mousePid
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
