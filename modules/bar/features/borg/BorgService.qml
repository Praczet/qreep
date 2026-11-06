import QtQuick
import Quickshell
import Quickshell.Io
import "../../../../core" as Core

QtObject {
    id: rootBorgService

    property QtObject log
    property var command: ["borg-pulse", "--qreep"]
    property var backupCommand: ["borg-backup-notify"]
    property string backupStatusBackend: "qreep"
    property string backupStatePath: ""
    property string backupFinalPath: ""
    property string quickshellTarget: "--path " + Quickshell.shellDir
    property int refreshInterval: 3600000
    property int backupPanelHideDelay: 2000
    property int backupActiveRefreshInterval: 1000
    property int backupIdleRefreshInterval: 10000
    property string text: " ?"
    property string className: "warning"
    property string status: "Borg status unknown"
    property var tooltip: ({ rows: [] })
    property string lastError
    property bool pendingRefresh: false
    property bool backupStateInitialized: false
    property bool backupPanelOpen: false
    // The last state.json text that failed to parse, so it is reported once.
    property string brokenStateText: ""
    // True when you opened the panel (click, IPC): then it takes keyboard
    // focus so Escape and a click elsewhere close it. A backup opening it by
    // itself must not steal focus from whatever you are typing in.
    property bool panelGrabsFocus: false
    // The hover line: when, and where to. The full card lives in the panel.
    readonly property string summary: {
        if (backupIsRunning())
            return "Backup running" + (backupProfile.length > 0 ? " · " + backupProfile : "");

        const last = tooltipValue("Last backup:");
        const target = tooltipValue("Target:");

        return (last.length > 0 ? "Last backup " + last : status) + (target.length > 0 ? " · " + target : "");
    }
    // Hidden on purpose: state polls and the final result leave the popup shut
    // until it is asked for again or a new backup starts.
    property bool backupProgressDismissed: false
    property bool backupWasRunning: false
    property string backupState: "idle"
    property string backupProfile: ""
    property string backupArchive: ""
    property string backupMessage: ""
    property string backupStartedAt: ""
    property string backupUpdatedAt: ""
    property string backupFinishedAt: ""
    property string backupCurrentPath: ""
    property string backupLastFileStatus: ""
    property string backupLastFilePath: ""
    property int backupFiles: 0
    property int backupRc: -1
    property double backupOriginalSize: 0
    property double backupCompressedSize: 0
    property double backupDeduplicatedSize: 0
    property string handledBackupTerminalKey: ""
    // The archive final.json says is finished. A "running" state for it
    // afterwards is the backup script's progress reader writing a late line.
    property string finishedBackupArchive: ""

    signal pulseRequested
    signal shakeRequested

    readonly property Core.Log fallbackLog: Core.Log {}

    readonly property Process backupRunner: Process {}

    readonly property Timer backupPanelHideTimer: Timer {
        interval: rootBorgService.backupPanelHideDelay
        repeat: false
        onTriggered: rootBorgService.backupPanelOpen = false
    }

    readonly property FileView backupStateFile: FileView {
        path: rootBorgService.backupStatePath
        preload: true
        watchChanges: true

        onLoaded: rootBorgService.applyBackupStateText(text())
        onTextChanged: rootBorgService.applyBackupStateText(text())
        onLoadFailed: error => {
            if (error !== FileViewError.FileNotFound || rootBorgService.backupStateInitialized)
                rootBorgService.warn("Borg state load failed:", FileViewError.toString(error));

            rootBorgService.backupStateInitialized = true;
        }
    }

    readonly property Timer backupActiveRefreshTimer: Timer {
        interval: rootBorgService.backupActiveRefreshInterval
        repeat: true
        running: rootBorgService.backupStatePath.length > 0 && rootBorgService.backupIsRunning()
        triggeredOnStart: true
        onTriggered: rootBorgService.requestBackupState()
    }

    readonly property Timer backupIdleRefreshTimer: Timer {
        interval: rootBorgService.backupIdleRefreshInterval
        repeat: true
        running: rootBorgService.backupStatePath.length > 0 && !rootBorgService.backupIsRunning()
        triggeredOnStart: true
        onTriggered: rootBorgService.requestBackupState()
    }

    readonly property Process backupFinalReader: Process {
        id: backupFinalReader

        stdout: StdioCollector {
            id: backupFinalStdout

            waitForEnd: true
        }

        stderr: StdioCollector {
            id: backupFinalStderr

            waitForEnd: true
        }

        onExited: (exitCode, exitStatus) => rootBorgService.applyBackupFinalOutput(backupFinalStdout.text, exitCode)
    }

    readonly property Process statusRunner: Process {
        id: statusRunner

        stdout: StdioCollector {
            id: stdoutCollector

            waitForEnd: true
        }

        stderr: StdioCollector {
            id: stderrCollector

            waitForEnd: true
        }

        onExited: (exitCode, exitStatus) => {
            rootBorgService.applyOutput(stdoutCollector.text, stderrCollector.text, exitCode);

            if (rootBorgService.pendingRefresh) {
                rootBorgService.pendingRefresh = false;
                rootBorgService.refresh();
            }
        }
    }

    readonly property Timer refreshTimer: Timer {
        interval: rootBorgService.refreshInterval
        repeat: true
        running: true
        onTriggered: rootBorgService.refresh()
    }

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-borg"

        function refresh() {
            rootBorgService.refreshWithPulse();
        }

        function showProgress() {
            rootBorgService.showProgress();
        }

        function hideProgress() {
            rootBorgService.hideProgress();
        }

        function toggleProgress() {
            rootBorgService.toggleProgress();
        }

        // The panel: status when idle, progress while a backup runs.
        function togglePanel() {
            rootBorgService.togglePanel();
        }

        function backup(): string {
            if (rootBorgService.backupIsRunning())
                return "already running";
            rootBorgService.runBackup();
            return "backup started";
        }
    }

    function refreshWithPulse() {
        pulseRequested();

        if (backupIsRunning()) {
            showProgress();
            applyBackupRunningStatus("");
            return;
        }

        refresh();
    }

    function refresh() {
        if (backupIsRunning()) {
            requestBackupState();
            applyBackupRunningStatus("");
            return;
        }

        if (statusRunner.running) {
            pendingRefresh = true;
            return;
        }

        statusRunner.running = false;
        statusRunner.command = command;
        statusRunner.running = true;
    }

    function showProgress() {
        backupPanelHideTimer.stop();
        requestBackupState();
        backupProgressDismissed = false;
        backupPanelOpen = true;
    }

    function hideProgress() {
        backupPanelHideTimer.stop();
        backupProgressDismissed = true;
        backupPanelOpen = false;
    }

    function toggleProgress() {
        if (backupPanelOpen)
            hideProgress();
        else
            showProgress();
    }

    // Opened on purpose, so it takes focus. Set before opening: the popup
    // reads grabFocus when it maps.
    function togglePanel() {
        if (backupPanelOpen) {
            hideProgress();
            return;
        }
        panelGrabsFocus = true;
        showProgress();
    }

    // "Last backup:" -> "Fri, 2026-11-06 08:27:29", from borg-pulse's rows.
    function tooltipValue(label) {
        const rows = tooltip && tooltip.rows ? tooltip.rows : [];

        for (let index = 0; index < rows.length; index++) {
            const columns = rows[index].columns;

            if (columns && columns.length >= 2 && String(columns[0].text || "") === label)
                return String(columns[1].text || "");
        }
        return "";
    }

    function runBackup() {
        info("Borg backup requested");
        backupPanelHideTimer.stop();
        handledBackupTerminalKey = "";
        backupState = "running";
        backupMessage = "Starting Borg backup";
        backupCurrentPath = "";
        backupLastFilePath = "";
        backupRc = -1;
        backupProgressDismissed = false;
        if (!backupPanelOpen)
            panelGrabsFocus = false;
        backupPanelOpen = true;

        backupRunner.running = false;
        backupRunner.command = backupCommand;
        backupRunner.environment = ({
            BORG_STATUS_BACKEND: backupStatusBackend,
            QREEP_QUICKSHELL_TARGET: quickshellTarget
        });
        backupRunner.startDetached();
    }

    function requestBackupState() {
        if (backupStatePath.length === 0)
            return;

        backupStateFile.reload();
    }

    function applyBackupStateText(text) {
        const contents = String(text || "").trim();

        if (contents.length === 0)
            return;

        try {
            applyBackupState(JSON.parse(contents));
            brokenStateText = "";
        } catch (error) {
            // Said once per broken file, not once per poll: the active poll is
            // every second, and a stuck file once produced 600 notifications.
            if (contents !== brokenStateText) {
                brokenStateText = contents;
                warn("Could not parse Borg state JSON:", error);
            }
            // A backup that finished while its state file got mangled still
            // left final.json behind; that check can end the "running" state.
            if (backupIsRunning())
                requestBackupFinal();
        }
    }

    function applyBackupState(payload) {
        const wasInitialized = backupStateInitialized;
        const previousState = backupState;
        const previousArchive = backupArchive;
        const nextState = String(payload.state || "idle");
        const nextArchive = String(payload.archive || "");
        const archiveChanged = previousArchive.length > 0 && nextArchive.length > 0 && previousArchive !== nextArchive;

        // Without this the panel flips running -> complete -> running every poll.
        if (nextState === "running" && nextArchive.length > 0 && nextArchive === finishedBackupArchive)
            return;

        if (isTerminalBackupState(nextState)) {
            if (nextArchive.length > 0)
                finishedBackupArchive = nextArchive;
            const nextFinishedAt = String(payload.finishedAt || "");
            const nextRc = numberValue(payload.rc, -1);
            const terminalKey = backupTerminalKey(nextState, nextArchive, nextFinishedAt, nextRc);

            if (terminalKey === handledBackupTerminalKey)
                return;

            handledBackupTerminalKey = terminalKey;

            if (!backupWasRunning && previousState !== "running") {
                backupStateInitialized = true;
                return;
            }
        }

        backupStateInitialized = true;
        backupState = nextState;
        backupProfile = String(payload.profile || payload.target || "");
        backupArchive = nextArchive;
        backupMessage = String(payload.message || "");
        backupStartedAt = String(payload.startedAt || "");
        backupUpdatedAt = String(payload.updatedAt || "");
        backupFinishedAt = String(payload.finishedAt || "");
        backupCurrentPath = String(payload.currentPath || "");
        backupLastFileStatus = String(payload.lastFileStatus || "");
        backupLastFilePath = String(payload.lastFilePath || "");
        backupFiles = numberValue(payload.files, numberValue(payload.stats && payload.stats.archive && payload.stats.archive.stats && payload.stats.archive.stats.nfiles, 0));
        backupRc = numberValue(payload.rc, -1);
        backupOriginalSize = numberValue(payload.originalSize, numberValue(payload.stats && payload.stats.archive && payload.stats.archive.stats && payload.stats.archive.stats.original_size, 0));
        backupCompressedSize = numberValue(payload.compressedSize, numberValue(payload.stats && payload.stats.archive && payload.stats.archive.stats && payload.stats.archive.stats.compressed_size, 0));
        backupDeduplicatedSize = numberValue(payload.deduplicatedSize, numberValue(payload.stats && payload.stats.archive && payload.stats.archive.stats && payload.stats.archive.stats.deduplicated_size, 0));

        if (nextState === "running") {
            backupPanelHideTimer.stop();
            if (previousState !== "running" || archiveChanged)
                backupProgressDismissed = false;
            if (!backupProgressDismissed && !backupPanelOpen) {
                panelGrabsFocus = false;
                backupPanelOpen = true;
            }
            handledBackupTerminalKey = "";
            applyBackupRunningStatus("");
            requestBackupFinal();

            if (!wasInitialized || previousState !== "running" || archiveChanged)
                pulseRequested();

            backupWasRunning = true;
            return;
        }

        if (isTerminalBackupState(nextState)) {
            if (!backupProgressDismissed && !backupPanelOpen) {
                panelGrabsFocus = false;
                backupPanelOpen = true;
            }
            backupWasRunning = false;
            shakeRequested();
            refresh();
            backupPanelHideTimer.restart();
        }
    }

    function requestBackupFinal() {
        if (backupFinalPath.length === 0 || backupFinalReader.running)
            return;

        backupFinalReader.command = ["cat", backupFinalPath];
        backupFinalReader.running = true;
    }

    function applyBackupFinalOutput(stdoutText, exitCode) {
        if (exitCode !== 0)
            return;

        const contents = String(stdoutText || "").trim();

        if (contents.length === 0)
            return;

        try {
            const payload = JSON.parse(contents);
            const archiveName = String(payload.archive && payload.archive.name || "");

            if (backupState !== "running" || archiveName.length === 0 || archiveName !== backupArchive)
                return;

            finishedBackupArchive = archiveName;

            applyBackupState({
                state: "success",
                archive: archiveName,
                profile: backupProfile,
                finishedAt: String(payload.archive && payload.archive.end || ""),
                rc: 0,
                stats: payload
            });
        } catch (error) {
            // final.json may be mid-write while Borg is still running. Ignore and retry on the next poll.
        }
    }

    function applyOutput(stdoutText, stderrText, exitCode) {
        const output = String(stdoutText || "").trim();

        if (output.length === 0) {
            const errorText = String(stderrText || "").trim();
            applyFailure(errorText.length > 0 ? errorText : "borg-pulse exited without output. Exit code: " + exitCode);
            return;
        }

        try {
            applyPayload(JSON.parse(output));
        } catch (error) {
            applyFailure("Could not parse borg-pulse JSON: " + error);
        }
    }

    function applyPayload(payload) {
        text = String(payload.text || " ?");
        className = String(payload.class || "warning");
        status = String(payload.status || "Borg status unknown");
        tooltip = payload.tooltip || ({ rows: [] });
        lastError = "";

        info("Borg status refreshed:", className, status);
    }

    function applyFailure(message) {
        if (backupIsRunning()) {
            applyBackupRunningStatus(message);
            return;
        }

        text = " !";
        className = "error";
        status = message;
        tooltip = ({
            rows: [
                { text: "WE ARE THE BORG", align: "center", bold: true },
                { text: message, align: "center", color: "{{error}}" }
            ]
        });
        lastError = message;

        warn(message);
    }

    function applyBackupRunningStatus(message) {
        text = "";
        className = "warning";
        status = "Borg backup running";
        tooltip = ({
            rows: [
                { text: "", size: 36, align: "right", bold: true, color: "{{warning}}" },
                { text: "BORG BACKUP", align: "center", size: 13, bold: true, color: "{{on_surface}}" },
                { text: "Backup running. Latest-archive checks can wait their turn.", size: 11, align: "center", color: "{{warning}}" },
                { blank: true },
                { columns: [{ text: "Profile:", color: "{{primary}}" }, { text: backupProfile.length > 0 ? backupProfile : "unknown", color: "{{on_surface}}" }] },
                { columns: [{ text: "Archive:", color: "{{primary}}" }, { text: backupArchive.length > 0 ? backupArchive : "pending", color: "{{on_surface}}" }] },
                { columns: [{ text: "Message:", color: "{{primary}}" }, { text: backupMessage.length > 0 ? backupMessage : message, color: "{{on_surface_variant}}" }] }
            ]
        });
        lastError = "";
    }

    function info() {
        (log || fallbackLog).info.apply(log || fallbackLog, arguments);
    }

    function warn() {
        (log || fallbackLog).warn.apply(log || fallbackLog, arguments);
    }

    function isTerminalBackupState(state) {
        return state === "success" || state === "error" || state === "failed";
    }

    function backupIsRunning() {
        return backupState === "running";
    }

    function backupTerminalKey(state, archive, finishedAt, rc) {
        return state + "|" + archive + "|" + finishedAt + "|" + rc;
    }

    function numberValue(value, fallback) {
        const numeric = Number(value);
        return Number.isFinite(numeric) ? numeric : fallback;
    }

    Component.onCompleted: {
        requestBackupState();
        refresh();
    }
}
