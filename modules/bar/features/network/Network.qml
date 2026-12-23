import QtQuick
import Quickshell
import Quickshell.Io

// Network controller: the service, IPC, and the big surface (a window or a full-screen
// page). The pill and its popup stay in the bar, anchored to each other.
Scope {
    id: rootNetwork

    required property QtObject theme
    property bool open: false
    // "wired", "wifi" or "bluetooth". Kept here so it survives the swap of frames.
    property string section: "wifi"
    // "window" (the default) or "page" (full screen); Ctrl+Enter swaps and remembers.
    readonly property string mode: theme.modules.bar.network.mode
    readonly property alias service: networkService

    NetworkService {
        id: networkService
    }

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-network"

        function toggle() {
            rootNetwork.toggle();
        }

        function showMe() {
            rootNetwork.show();
        }

        function hideMe() {
            rootNetwork.hide();
        }

        // wired, wifi or bluetooth.
        function showSection(section: string): string {
            if (["wired", "wifi", "bluetooth"].indexOf(section) === -1)
                return "no section called " + section + ", use wired, wifi or bluetooth";

            rootNetwork.section = section;
            rootNetwork.show();
            return "showing " + section;
        }

        function toggleMode() {
            rootNetwork.toggleMode();
        }

        function state(): string {
            return "open=" + rootNetwork.open
                + " mode=" + rootNetwork.mode
                + " section=" + rootNetwork.section
                + " wired=" + networkService.wiredActive
                + " wifi=" + networkService.wifiStateText
                + " bluetooth=" + networkService.bluetoothStateText;
        }
    }

    LazyLoader {
        active: rootNetwork.open && rootNetwork.mode === "window"

        NetworkWindow {
            theme: rootNetwork.theme
            service: networkService
            section: rootNetwork.section

            onSectionRequested: section => rootNetwork.section = section
            onModeToggleRequested: rootNetwork.toggleMode()
            onCloseRequested: rootNetwork.hide()
        }
    }

    LazyLoader {
        active: rootNetwork.mode === "page" && (rootNetwork.open || closeTimer.running)

        NetworkPage {
            theme: rootNetwork.theme
            service: networkService
            section: rootNetwork.section
            panelOpen: rootNetwork.open

            onSectionRequested: section => rootNetwork.section = section
            onModeToggleRequested: rootNetwork.toggleMode()
            onCloseRequested: rootNetwork.hide()
        }
    }

    // Keeps the full-screen page alive while it leaves.
    Timer {
        id: closeTimer

        interval: rootNetwork.theme.modules.bar.network.exitDuration + 40
    }

    // Wi-Fi switched on while this is open: start looking.
    Connections {
        target: networkService

        function onWifiEnabledChanged() {
            if (rootNetwork.open)
                networkService.forceWifiRescan();
        }
    }

    function show() {
        closeTimer.stop();
        if (open)
            return;

        networkService.refreshWiredDetails();
        networkService.beginWifiManager();
        open = true;
    }

    function hide() {
        if (!open)
            return;

        closeTimer.restart();
        open = false;
        networkService.endWifiManager();
    }

    function toggle() {
        if (open)
            hide();
        else
            show();
    }

    // Window is the default, so going back to it drops the key.
    function toggleMode() {
        closeTimer.stop();
        if (mode === "window")
            theme.config.set("network.mode", "page");
        else
            theme.config.unset("network.mode");
    }
}
