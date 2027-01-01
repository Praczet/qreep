import QtQuick

// Pairs a Bluetooth device so that it stays paired, and says so when it does not.
// BlueZ saves the key only while the adapter is pairable, and device.pair() does not
// see to that. One device at a time; the adapter gets its old setting back.
QtObject {
    id: rootBluetoothPairing

    property var adapter: null
    property var device: null
    property string deviceLabel: ""
    // "", "preparing", "pairing" or "connecting"
    property string step: ""
    property string statusText: ""
    property string errorText: ""
    property bool restorePairable: false
    readonly property bool busy: step.length > 0

    property int prepareMs: 300
    property int pairMs: 60000
    property int bondGraceMs: 2000
    property int retryMs: 1500
    property int connectMs: 50000
    property int attemptsLeft: 0

    // "Connected" is also true for the bare link that pairing leaves behind, which drops
    // after a few seconds, and device.connect() refuses to run on it. So the owner asks
    // BlueZ for the real connection (sound, keys) and answers with connectionAnswered().
    signal connectionWanted(var device)
    signal connectionAbandoned

    // The adapter needs a moment to become pairable.
    readonly property Timer prepareTimer: Timer {
        interval: rootBluetoothPairing.prepareMs
        onTriggered: rootBluetoothPairing.startPairing()
    }

    readonly property Timer pairTimer: Timer {
        interval: rootBluetoothPairing.pairMs
        onTriggered: {
            if (rootBluetoothPairing.device)
                rootBluetoothPairing.device.cancelPair();
            rootBluetoothPairing.fail(rootBluetoothPairing.pairingFailure());
        }
    }

    // "Pairing ended" can arrive just before "the key is saved".
    readonly property Timer bondTimer: Timer {
        interval: rootBluetoothPairing.bondGraceMs
        onTriggered: rootBluetoothPairing.fail(rootBluetoothPairing.pairingFailure())
    }

    readonly property Timer retryTimer: Timer {
        interval: rootBluetoothPairing.retryMs
        onTriggered: rootBluetoothPairing.askForConnection()
    }

    readonly property Timer connectTimer: Timer {
        interval: rootBluetoothPairing.connectMs
        onTriggered: rootBluetoothPairing.fail(rootBluetoothPairing.connectionFailure())
    }

    readonly property Connections deviceConnections: Connections {
        target: rootBluetoothPairing.device

        function onBondedChanged() {
            rootBluetoothPairing.checkBond();
        }

        function onPairingChanged() {
            const pairing = rootBluetoothPairing;

            if (pairing.step !== "pairing")
                return;
            if (pairing.device.pairing)
                pairing.bondTimer.stop();
            else if (!pairing.device.bonded)
                pairing.bondTimer.restart();
        }
    }

    Component.onDestruction: restoreAdapter()

    function pair(target, label) {
        if (!target || !adapter || busy)
            return;

        begin(target, label);
        statusText = "Pairing with " + deviceLabel + "...";
        step = "preparing";
        if (!adapter.pairable) {
            restorePairable = true;
            adapter.pairable = true;
        }
        prepareTimer.restart();
    }

    function connectTo(target, label) {
        if (!target || busy)
            return;

        begin(target, label);
        startConnecting();
    }

    function cancel() {
        const target = device;
        const wasPairing = step === "pairing";

        finish();
        statusText = "";
        if (target && wasPairing)
            target.cancelPair();
    }

    function clearMessage() {
        errorText = "";
        if (!busy)
            statusText = "";
    }

    function begin(target, label) {
        device = target;
        deviceLabel = label;
        errorText = "";
    }

    function startPairing() {
        if (!device) {
            fail(pairingFailure());
            return;
        }

        step = "pairing";
        pairTimer.restart();
        device.pair();
        checkBond();
    }

    function checkBond() {
        if (step !== "pairing" || !device || !device.bonded)
            return;

        pairTimer.stop();
        bondTimer.stop();
        // Trusted devices may reconnect by themselves.
        device.trusted = true;
        restoreAdapter();
        startConnecting();
    }

    function startConnecting() {
        step = "connecting";
        statusText = "Connecting to " + deviceLabel + "...";
        attemptsLeft = 2;
        connectTimer.restart();
        askForConnection();
    }

    function askForConnection() {
        if (step !== "connecting")
            return;
        if (!device) {
            fail(connectionFailure());
            return;
        }

        attemptsLeft--;
        connectionWanted(device);
    }

    // The link left by pairing can drop during the first attempt, so there is a second.
    function connectionAnswered(connected) {
        if (step !== "connecting")
            return;

        if (connected) {
            statusText = "Connected to " + deviceLabel + ".";
            finish();
        } else if (attemptsLeft > 0) {
            retryTimer.restart();
        } else {
            fail(connectionFailure());
        }
    }

    function connectionFailure() {
        return "Could not connect to " + deviceLabel + ". Turn it on, bring it closer, and press Connect. If that fails again, press Forget and pair it again.";
    }

    function pairingFailure() {
        if (device && device.paired && !device.bonded)
            return deviceLabel + " paired, but the pairing was not saved, so it will not reconnect. Press Forget, put it in pairing mode, and pair it again.";
        return "Could not pair with " + deviceLabel + ". Put it in pairing mode, bring it closer, and press Pair again. A device that asks for a PIN needs bluetoothctl.";
    }

    function fail(message) {
        finish();
        statusText = "";
        errorText = message;
    }

    function finish() {
        if (step === "connecting")
            connectionAbandoned();
        retryTimer.stop();
        prepareTimer.stop();
        pairTimer.stop();
        bondTimer.stop();
        connectTimer.stop();
        restoreAdapter();
        step = "";
        device = null;
    }

    function restoreAdapter() {
        if (restorePairable && adapter)
            adapter.pairable = false;
        restorePairable = false;
    }
}
