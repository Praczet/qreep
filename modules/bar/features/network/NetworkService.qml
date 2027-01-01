import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth

QtObject {
    id: rootNetworkService

    readonly property var networkDevices: Networking.devices.values
    readonly property var bluetoothDevices: Bluetooth.devices.values
    readonly property var bluetoothAdapter: Bluetooth.defaultAdapter
    readonly property var wifiDevice: firstDevice(DeviceType.Wifi)
    readonly property var wiredDevice: firstDevice(DeviceType.Wired)
    readonly property var wifiNetworks: wifiDevice ? wifiDevice.networks.values : []
    readonly property var activeWifi: firstConnectedNetwork(wifiNetworks)
    readonly property var connectedBluetoothDevices: connectedDevices(bluetoothDevices)

    readonly property bool wiredAvailable: wiredDevice !== null
    readonly property bool wiredActive: wiredAvailable && (wiredDevice.connected || wiredDevice.state === ConnectionState.Connected || wiredDevice.hasLink)
    readonly property string wiredStateText: wiredState()
    readonly property string wiredIcon: wiredActive ? "󰛳" : "󰲛"
    readonly property string wiredInfo: wiredAvailable ? wiredStateText : "no wired device"

    readonly property bool wifiHardwareEnabled: Networking.wifiHardwareEnabled
    readonly property bool wifiEnabled: Networking.wifiEnabled
    readonly property bool wifiScanning: wifiDevice !== null && wifiDevice.scannerEnabled
    readonly property bool wifiConnected: activeWifi !== null
    readonly property int wifiSignal: wifiConnected ? normalizedPercent(activeWifi.signalStrength) : 0
    readonly property string wifiStateText: wifiState()
    readonly property string wifiIcon: wifiGlyph()
    readonly property string wifiInfo: wifiInfoText()

    readonly property bool bluetoothAvailable: bluetoothAdapter !== null
    readonly property bool bluetoothEnabled: bluetoothAvailable && bluetoothAdapter.enabled
    readonly property bool bluetoothDiscovering: bluetoothAvailable && bluetoothAdapter.discovering
    readonly property bool bluetoothConnected: connectedBluetoothDevices.length > 0
    readonly property string bluetoothStateText: bluetoothState()
    readonly property string bluetoothIcon: bluetoothGlyph()
    readonly property string bluetoothInfo: bluetoothInfoText()
    property string wiredIp: "--"
    property string wiredGateway: "--"
    property string wiredDns: "--"
    property string wiredDetailsStatus: "Not loaded"
    property string lastCopiedText: ""
    property bool wifiManagerActive: false
    property var pendingWifiNetwork: null
    property string pendingWifiName: ""
    property string wifiConnectionStatus: ""
    property string wifiConnectionError: ""
    property string failedWifiName: ""

    readonly property bool wifiConnectionBusy: pendingWifiNetwork !== null

    readonly property string tooltipTitle: "Network"
    readonly property string tooltipContent: [
        "Wired: " + wiredInfo,
        "Wi-Fi: " + wifiInfo,
        "Bluetooth: " + bluetoothInfo
    ].join("\n")

    readonly property Process wiredDetailsRunner: Process {
        stdout: StdioCollector {
            id: wiredDetailsStdout
            waitForEnd: true
        }

        stderr: StdioCollector {
            id: wiredDetailsStderr
            waitForEnd: true
        }

        onExited: (exitCode, exitStatus) => rootNetworkService.applyWiredDetails(wiredDetailsStdout.text, wiredDetailsStderr.text, exitCode)
    }

    readonly property BluetoothPairing bluetoothPairing: BluetoothPairing {
        adapter: rootNetworkService.bluetoothAdapter
        onConnectionWanted: device => {
            bluetoothConnectRunner.command = ["busctl", "--system", "--timeout=20", "call", "org.bluez", device.dbusPath, "org.bluez.Device1", "Connect"];
            bluetoothConnectRunner.running = true;
        }
        onConnectionAbandoned: bluetoothConnectRunner.running = false
    }

    // Answers when sound or input is really connected, unlike device.connect().
    readonly property Process bluetoothConnectRunner: Process {
        stderr: StdioCollector {
            id: bluetoothConnectStderr
            waitForEnd: true
        }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0 && rootNetworkService.bluetoothPairing.busy)
                console.warn("Bluetooth connect failed:", bluetoothConnectStderr.text.trim());
            rootNetworkService.bluetoothPairing.connectionAnswered(exitCode === 0);
        }
    }

    readonly property Timer scanStopTimer: Timer {
        interval: 10000
        repeat: false
        onTriggered: {
            if (rootNetworkService.wifiDevice && !rootNetworkService.wifiManagerActive)
                rootNetworkService.wifiDevice.scannerEnabled = false;
        }
    }

    readonly property Timer scanRestartTimer: Timer {
        interval: 250
        repeat: false
        onTriggered: {
            if (rootNetworkService.wifiDevice && rootNetworkService.wifiEnabled)
                rootNetworkService.wifiDevice.scannerEnabled = true;
        }
    }

    readonly property Timer connectionTimeout: Timer {
        interval: 30000
        repeat: false
        onTriggered: {
            if (rootNetworkService.pendingWifiNetwork)
                rootNetworkService.failWifiConnection("The connection attempt timed out. The access point may have disappeared.");
        }
    }

    readonly property Connections pendingWifiConnections: Connections {
        target: rootNetworkService.pendingWifiNetwork
        ignoreUnknownSignals: true

        function onConnectionFailed(reason) {
            rootNetworkService.failWifiConnection(rootNetworkService.connectionFailureText(reason));
        }

        function onConnectedChanged() {
            if (rootNetworkService.pendingWifiNetwork && rootNetworkService.pendingWifiNetwork.connected)
                rootNetworkService.finishWifiConnection();
        }
    }

    // Quickshell can only connect with a PSK or a profile that already exists,
    // so nmcli builds the enterprise one. The password goes over stdin.
    property string enterprisePassword: ""
    readonly property string enterpriseJoinScript: Quickshell.shellDir + "/modules/bar/features/network/wifi-enterprise-join"

    readonly property Process enterpriseRunner: Process {
        stdout: StdioCollector {}

        stderr: StdioCollector {
            id: enterpriseStderr
            waitForEnd: true
        }

        onStarted: {
            write(rootNetworkService.enterprisePassword + "\n");
            rootNetworkService.enterprisePassword = "";
            stdinEnabled = false;
        }

        onExited: exitCode => rootNetworkService.finishEnterpriseJoin(exitCode, enterpriseStderr.text)
    }

    readonly property Timer wiredReconnectTimer: Timer {
        interval: 900
        repeat: false
        onTriggered: {
            if (rootNetworkService.wiredDevice && rootNetworkService.wiredDevice.network)
                rootNetworkService.wiredDevice.network.connect();
        }
    }

    function firstDevice(type) {
        for (let index = 0; index < networkDevices.length; index++) {
            const device = networkDevices[index];

            if (device.type === type)
                return device;
        }

        return null;
    }

    function firstConnectedNetwork(networks) {
        for (let index = 0; index < networks.length; index++) {
            const network = networks[index];

            if (network.connected)
                return network;
        }

        return null;
    }

    function connectedDevices(devices) {
        const result = [];

        for (let index = 0; index < devices.length; index++) {
            const device = devices[index];

            if (device.connected)
                result.push(device);
        }

        return result;
    }

    function knownWifiNetworks() {
        const result = [];

        for (let index = 0; index < wifiNetworks.length; index++) {
            const network = wifiNetworks[index];

            if (network.known)
                result.push(network);
        }

        return result;
    }

    function availableWifiNetworks() {
        const result = [];

        for (let index = 0; index < wifiNetworks.length; index++) {
            const network = wifiNetworks[index];

            if (!network.connected)
                result.push(network);
        }

        return result;
    }

    function wifiManagerNetworks() {
        const byName = {};

        for (let index = 0; index < wifiNetworks.length; index++) {
            const network = wifiNetworks[index];
            const name = String(network.name || "").trim();

            if (name.length === 0)
                continue;

            const current = byName[name];
            if (!current || network.connected || normalizedPercent(network.signalStrength) > normalizedPercent(current.signalStrength))
                byName[name] = network;
        }

        return Object.keys(byName).map(name => byName[name]).sort((left, right) => {
            if (left.connected !== right.connected)
                return left.connected ? -1 : 1;
            if (left.known !== right.known)
                return left.known ? -1 : 1;

            // By bars, not percent, or the list reshuffles while you aim at it.
            const bars = signalBars(right) - signalBars(left);

            return bars !== 0 ? bars : String(left.name).localeCompare(String(right.name));
        });
    }

    function findWifiNetwork(name) {
        const wantedName = String(name || "");
        const networks = wifiManagerNetworks();

        for (let index = 0; index < networks.length; index++) {
            if (networks[index].name === wantedName)
                return networks[index];
        }

        return null;
    }

    function pairedBluetoothDevices() {
        const result = [];

        for (let index = 0; index < bluetoothDevices.length; index++) {
            const device = bluetoothDevices[index];

            if (device.paired || device.bonded || device.connected)
                result.push(device);
        }

        return result;
    }

    function nearbyBluetoothDevices() {
        const result = [];

        for (let index = 0; index < bluetoothDevices.length; index++) {
            const device = bluetoothDevices[index];

            if (!device.paired && !device.bonded && !device.connected)
                result.push(device);
        }

        return result;
    }

    function refreshWiredDetails() {
        if (!wiredAvailable || !wiredDevice.name) {
            wiredIp = "--";
            wiredGateway = "--";
            wiredDns = "--";
            wiredDetailsStatus = "No wired device";
            return;
        }

        wiredDetailsStatus = "Loading...";
        wiredDetailsRunner.running = false;
        wiredDetailsRunner.command = ["nmcli", "-t", "-f", "IP4.ADDRESS,IP4.GATEWAY,IP4.DNS", "device", "show", wiredDevice.name];
        wiredDetailsRunner.running = true;
    }

    function restartWired() {
        if (!wiredDevice)
            return;

        wiredDevice.disconnect();
        wiredReconnectTimer.restart();
    }

    function applyWiredDetails(stdoutText, stderrText, exitCode) {
        if (exitCode !== 0) {
            wiredIp = "--";
            wiredGateway = "--";
            wiredDns = "--";
            wiredDetailsStatus = String(stderrText || "Could not load wired details").trim();
            return;
        }

        const lines = String(stdoutText || "").split(/\r?\n/);
        const dns = [];

        wiredIp = "--";
        wiredGateway = "--";

        for (let index = 0; index < lines.length; index++) {
            const line = lines[index].trim();
            const separator = line.indexOf(":");

            if (separator < 0)
                continue;

            const key = line.slice(0, separator);
            const value = line.slice(separator + 1);

            if (key === "IP4.ADDRESS[1]")
                wiredIp = value.split("/")[0] || value;
            else if (key === "IP4.GATEWAY")
                wiredGateway = value || "--";
            else if (key.indexOf("IP4.DNS") === 0 && value.length > 0)
                dns.push(value);
        }

        wiredDns = dns.length > 0 ? dns.join(", ") : "--";
        wiredDetailsStatus = "Loaded";
    }

    function toggleWifiEnabled() {
        Networking.wifiEnabled = !Networking.wifiEnabled;
    }

    function scanWifi() {
        if (!wifiDevice || !wifiEnabled)
            return;

        wifiDevice.scannerEnabled = true;
        if (!wifiManagerActive)
            scanStopTimer.restart();
    }

    function forceWifiRescan() {
        if (!wifiDevice || !wifiEnabled)
            return;

        wifiDevice.scannerEnabled = false;
        scanRestartTimer.restart();
    }

    function beginWifiManager() {
        wifiManagerActive = true;
        wifiConnectionError = "";
        scanStopTimer.stop();
        scanWifi();
    }

    function endWifiManager() {
        wifiManagerActive = false;
        scanRestartTimer.stop();

        if (wifiDevice)
            wifiDevice.scannerEnabled = false;
    }

    function connectWifi(network, password) {
        if (!network || wifiConnectionBusy)
            return;

        pendingWifiNetwork = network;
        pendingWifiName = String(network.name || "Wi-Fi network");
        wifiConnectionStatus = "Connecting to " + pendingWifiName + "...";
        wifiConnectionError = "";
        connectionTimeout.restart();

        if (password && password.length > 0)
            network.connectWithPsk(password);
        else
            network.connect();
    }

    function isEnterprise(network) {
        return !!network && (network.security === WifiSecurityType.Wpa2Eap || network.security === WifiSecurityType.WpaEap || network.security === WifiSecurityType.Wpa3SuiteB192);
    }

    function connectEnterprise(network, form) {
        if (!network || wifiConnectionBusy || enterpriseRunner.running)
            return;

        pendingWifiNetwork = network;
        pendingWifiName = String(network.name || "Wi-Fi network");
        wifiConnectionStatus = "Connecting to " + pendingWifiName + "...";
        wifiConnectionError = "";
        // The script has its own 60 second limit; a login can take a while.
        connectionTimeout.stop();
        enterprisePassword = form.password;
        enterpriseRunner.command = ["bash", enterpriseJoinScript, pendingWifiName, form.eap, form.phase2, form.identity, form.anonymous, form.domain, form.caFile];
        enterpriseRunner.stdinEnabled = true;
        enterpriseRunner.running = true;
    }

    function finishEnterpriseJoin(exitCode, stderrText) {
        // The connected signal may already have finished this.
        if (!pendingWifiNetwork)
            return;

        if (exitCode === 0)
            finishWifiConnection();
        else
            failWifiConnection(enterpriseFailureText(stderrText));
    }

    function enterpriseFailureText(stderrText) {
        const lines = String(stderrText || "").split("\n").map(line => line.trim()).filter(line => line.length > 0 && line.indexOf("successfully") === -1);
        const last = lines.length > 0 ? lines[lines.length - 1] : "";

        if (/secrets were required|no-secrets|802\.1x|supplicant/i.test(last))
            return "Sign-in failed. Check the username and password, and the settings under Advanced.";

        if (/timeout|timed out/i.test(last))
            return "The connection attempt timed out.";

        return last.length > 0 ? last.replace(/^Error:\s*/, "") : "Could not join the network.";
    }

    function finishWifiConnection() {
        connectionTimeout.stop();
        wifiConnectionStatus = "Connected to " + pendingWifiName + ".";
        failedWifiName = "";
        pendingWifiNetwork = null;
        pendingWifiName = "";
    }

    function failWifiConnection(message) {
        connectionTimeout.stop();
        failedWifiName = pendingWifiName;
        wifiConnectionError = String(message || "Could not connect to the Wi-Fi network.");
        wifiConnectionStatus = "";
        pendingWifiNetwork = null;
        pendingWifiName = "";
    }

    function clearWifiConnectionMessage() {
        wifiConnectionError = "";
        wifiConnectionStatus = "";
    }

    function connectionFailureText(reason) {
        switch (reason) {
        case ConnectionFailReason.NoSecrets:
            return "A password is required, or the saved password is no longer accepted.";
        case ConnectionFailReason.WifiAuthTimeout:
        case ConnectionFailReason.WifiClientFailed:
            return "Authentication failed. Check the password and try again.";
        case ConnectionFailReason.WifiNetworkLost:
            return "The Wi-Fi network disappeared during the connection attempt.";
        case ConnectionFailReason.WifiClientDisconnected:
            return "NetworkManager disconnected before the connection completed.";
        default:
            return "NetworkManager could not complete the connection.";
        }
    }

    function disconnectNetwork(network) {
        if (network)
            network.disconnect();
    }

    function forgetNetwork(network) {
        if (network)
            network.forget();
    }

    function toggleBluetoothEnabled() {
        if (bluetoothAdapter)
            bluetoothAdapter.enabled = !bluetoothAdapter.enabled;
    }

    function toggleBluetoothDiscovery() {
        if (bluetoothAdapter)
            bluetoothAdapter.discovering = !bluetoothAdapter.discovering;
    }

    function connectBluetooth(device) {
        bluetoothPairing.connectTo(device, deviceName(device));
    }

    function disconnectBluetooth(device) {
        if (device && bluetoothPairing.device === device)
            bluetoothPairing.cancel();
        if (device)
            device.disconnect();
    }

    function pairBluetooth(device) {
        bluetoothPairing.pair(device, deviceName(device));
    }

    function cancelBluetoothPairing(device) {
        if (device && bluetoothPairing.device === device)
            bluetoothPairing.cancel();
        else if (device)
            device.cancelPair();
    }

    function forgetBluetooth(device) {
        if (device && bluetoothPairing.device === device)
            bluetoothPairing.cancel();
        if (device)
            device.forget();
    }

    function passwordCommand(name) {
        return "nmcli -s -g 802-11-wireless-security.psk connection show " + shellQuote(name);
    }

    function copyPasswordCommand(name) {
        const command = passwordCommand(name);
        Quickshell.clipboardText = command;
        lastCopiedText = "Copied password retrieval command for " + name;
    }

    function shellQuote(value) {
        return "'" + String(value || "").replace(/'/g, "'\"'\"'") + "'";
    }

    function wiredState() {
        if (!wiredAvailable)
            return "no wired device";

        const name = wiredDevice.name || "Wired";
        const state = ConnectionState.toString(wiredDevice.state).toLowerCase();
        let details = state;

        if (wiredDevice.hasLink !== undefined && !wiredDevice.hasLink)
            details = "no link";
        else if (wiredDevice.linkSpeed > 0)
            details += " - " + wiredDevice.linkSpeed + " Mb/s";

        if (!wiredDevice.nmManaged)
            details += " - unmanaged";

        return name + " - " + details;
    }

    function wifiState() {
        if (!wifiHardwareEnabled)
            return "hardware disabled";

        if (!wifiEnabled)
            return "off";

        if (wifiScanning)
            return "scanning";

        if (!wifiConnected)
            return "on - no connection";

        if (activeWifi.stateChanging)
            return ConnectionState.toString(activeWifi.state).toLowerCase();

        if (Networking.connectivity === NetworkConnectivity.Portal)
            return "captive portal";

        if (Networking.connectivity === NetworkConnectivity.Limited)
            return "limited connectivity";

        if (Networking.connectivity === NetworkConnectivity.None)
            return "no internet";

        return "connected";
    }

    function bluetoothState() {
        if (!bluetoothAvailable)
            return "no adapter";

        if (bluetoothAdapter.state === BluetoothAdapterState.Blocked)
            return "blocked";

        if (bluetoothAdapter.state === BluetoothAdapterState.Enabling)
            return "enabling";

        if (bluetoothAdapter.state === BluetoothAdapterState.Disabling)
            return "disabling";

        if (!bluetoothEnabled)
            return "off";

        if (bluetoothDiscovering)
            return "discovering";

        if (bluetoothConnected)
            return "connected";

        return "on - no device connected";
    }

    function wifiInfoText() {
        if (!wifiConnected)
            return wifiStateText;

        const security = WifiSecurityType.toString(activeWifi.security);
        return activeWifi.name + " - " + wifiSignal + "% - " + wifiStateText + (security.length > 0 ? " - " + security : "");
    }

    function bluetoothInfoText() {
        if (!bluetoothConnected)
            return bluetoothStateText;

        const names = [];

        for (let index = 0; index < connectedBluetoothDevices.length; index++) {
            const device = connectedBluetoothDevices[index];
            let label = deviceName(device);

            if (device.batteryAvailable)
                label += " " + normalizedPercent(device.battery) + "%";

            names.push(label);
        }

        return bluetoothStateText + ": " + names.join(", ");
    }

    function wifiGlyph() {
        if (!wifiHardwareEnabled || !wifiEnabled)
            return "󰤭";

        if (!wifiConnected)
            return "󰤩";

        return "󰤨";
    }

    function bluetoothGlyph() {
        if (!bluetoothAvailable || !bluetoothEnabled)
            return "󰂲";

        if (!bluetoothConnected)
            return "";

        return "";
    }

    // 0 to 3, one per quarter of the signal.
    function signalBars(network) {
        return network ? Math.min(3, Math.floor(normalizedPercent(network.signalStrength) / 25)) : 0;
    }

    function signalIcon(network) {
        return ["󰤟", "󰤢", "󰤥", "󰤨"][signalBars(network)];
    }

    function deviceName(device) {
        return device ? (device.name || device.deviceName || device.address || "Unknown device") : "Unknown device";
    }

    function findBluetoothDevice(address) {
        return bluetoothDevices.find(device => device.address === address) || null;
    }

    // How each of the three is, in a word or two, for the popup and the window.
    function wiredWord() {
        if (!wiredAvailable)
            return "no port";
        if (!wiredActive)
            return "unplugged";
        return wiredDevice.linkSpeed > 0 ? speedText(wiredDevice.linkSpeed) : "connected";
    }

    function wifiWord() {
        if (!wifiHardwareEnabled)
            return "blocked";
        if (!wifiEnabled)
            return "off";
        return wifiConnected ? activeWifi.name : "no network";
    }

    function bluetoothWord() {
        if (!bluetoothAvailable)
            return "no adapter";
        if (!bluetoothEnabled)
            return "off";
        if (!bluetoothConnected)
            return "no device";
        return connectedBluetoothDevices.length === 1 ? deviceName(connectedBluetoothDevices[0]) : connectedBluetoothDevices.length + " devices";
    }

    function speedText(megabits) {
        return megabits >= 1000 ? (megabits / 1000) + " Gb/s" : megabits + " Mb/s";
    }

    function normalizedPercent(value) {
        const parsed = Number(value);

        if (!Number.isFinite(parsed))
            return 0;

        return Math.max(0, Math.min(100, Math.round(parsed <= 1 ? parsed * 100 : parsed)));
    }
}
