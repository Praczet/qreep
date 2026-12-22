import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Everything about the backups on one card: when the last one ran, where it went,
// the rules, and how to get files back. The facts come from tools/backup/backup.py,
// which reads what the Borg scripts leave behind and never opens the repository.
// The bar's Borg pill stays the daily view; this is the "how does this work again" view.
Scope {
    id: rootBackup

    required property QtObject theme

    readonly property QtObject bt: theme.modules.backup
    property bool open: false
    property var targetScreen: null
    // backup.py's answer, or null before the first one.
    property var facts: null
    property string failure: ""
    // What the last mount or unmount said when it failed.
    property string mountFailure: ""
    readonly property bool loading: reader.running
    readonly property bool mounting: mounter.running
    readonly property bool mounted: facts !== null && facts.mount.mounted

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-backup"

        function toggle(): void {
            if (rootBackup.open)
                rootBackup.hide();
            else
                rootBackup.show();
        }

        function showMe(): void {
            rootBackup.show();
        }

        function hideMe(): void {
            rootBackup.hide();
        }

        function refresh(): void {
            rootBackup.refresh();
        }

        function state(): string {
            return JSON.stringify(rootBackup.facts);
        }
    }

    Process {
        id: reader

        command: ["python3", Quickshell.shellDir + "/tools/backup/backup.py", "overview"]

        stdout: StdioCollector {
            id: readerOutput
            waitForEnd: true
        }
        stderr: StdioCollector {
            id: readerErrors
            waitForEnd: true
        }

        onExited: exitCode => {
            try {
                if (exitCode !== 0)
                    throw new Error(readerErrors.text.trim().split("\n").pop() || "exit " + exitCode);
                rootBackup.facts = JSON.parse(readerOutput.text);
                rootBackup.failure = "";
            } catch (error) {
                rootBackup.failure = String(error.message || error);
                console.warn("qreep-backup:", rootBackup.failure);
            }
        }
    }

    // borg-mount-last and borg-umount-last, the same commands the card tells you about.
    Process {
        id: mounter

        stderr: StdioCollector {
            id: mounterErrors
            waitForEnd: true
        }

        onExited: exitCode => {
            rootBackup.mountFailure = exitCode === 0 ? "" : (mounterErrors.text.trim().split("\n").pop() || "exit " + exitCode);
            rootBackup.refresh();
        }
    }

    Timer {
        interval: rootBackup.bt.refreshInterval
        repeat: true
        running: rootBackup.open
        onTriggered: rootBackup.refresh()
    }

    Timer {
        id: closeTimer

        interval: rootBackup.bt.animationDuration + 40
    }

    LazyLoader {
        active: rootBackup.open || closeTimer.running

        BackupPanel {
            controller: rootBackup
            theme: rootBackup.theme
            targetScreen: rootBackup.targetScreen
        }
    }

    function show(): void {
        const monitor = Hyprland.focusedMonitor;

        targetScreen = monitor ? Quickshell.screens.find(screen => screen.name === monitor.name) || null : null;
        refresh();
        open = true;
    }

    function hide(): void {
        if (!open)
            return;
        // Timer first: the loader stays active on it, or the page dies before it can leave.
        closeTimer.restart();
        open = false;
    }

    function refresh(): void {
        if (!reader.running)
            reader.running = true;
    }

    function toggleMount(): void {
        if (mounter.running)
            return;
        mountFailure = "";
        mounter.command = [mounted ? "borg-umount-last" : "borg-mount-last"];
        mounter.running = true;
    }

    function openMount(): void {
        if (facts)
            Quickshell.execDetached(["xdg-open", facts.mount.path]);
    }
}
