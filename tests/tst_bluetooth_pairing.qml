import QtQuick
import QtTest
import "../modules/bar/features/network" as Network

TestCase {
    id: testCase
    name: "BluetoothPairing"

    component FakeAdapter: QtObject {
        property bool pairable: false
    }

    component FakeDevice: QtObject {
        property var adapter
        property bool paired: false
        property bool bonded: false
        property bool pairing: false
        property bool connected: false
        property bool trusted: false
        property bool refuses: false
        // How many connection attempts fail before one works.
        property int drops: 0
        property int attempts: 0
        property int cancelled: 0

        function pair() {
            pairing = true;
            if (!refuses) {
                paired = true;
                // Like BlueZ: no saved key unless the adapter is pairable.
                // ...and the bare link already counts as connected.
                connected = true;
                bonded = adapter.pairable;
            }
            pairing = false;
        }
        function cancelPair() { cancelled++; }
    }

    Component { id: adapterMaker; FakeAdapter {} }
    Component { id: deviceMaker; FakeDevice {} }
    Component {
        id: pairingMaker
        Network.BluetoothPairing { prepareMs: 1; bondGraceMs: 20; retryMs: 5; connectMs: 500; pairMs: 200
            onConnectionWanted: device => {
                device.attempts++;
                device.connected = device.attempts > device.drops;
                connectionAnswered(device.connected);
            }
        }
    }

    function make(options) {
        const adapter = createTemporaryObject(adapterMaker, testCase);
        const device = createTemporaryObject(deviceMaker, testCase, Object.assign({ adapter: adapter }, options));
        const pairing = createTemporaryObject(pairingMaker, testCase, { adapter: adapter });
        return { adapter, device, pairing };
    }

    function test_pairs_trusts_and_connects() {
        const t = make({});
        t.pairing.pair(t.device, "Speaker");
        verify(t.adapter.pairable);
        tryCompare(t.pairing, "busy", false);
        verify(t.device.bonded && t.device.trusted && t.device.connected);
        compare(t.device.attempts, 1);
        compare(t.adapter.pairable, false);
        compare(t.pairing.statusText, "Connected to Speaker.");
        compare(t.pairing.errorText, "");
    }

    function test_tries_again_when_the_pairing_link_drops() {
        const t = make({ drops: 1 });
        t.pairing.pair(t.device, "Speaker");
        tryCompare(t.pairing, "busy", false);
        compare(t.device.attempts, 2);
        verify(t.device.connected);
        compare(t.pairing.errorText, "");
    }

    function test_keeps_an_adapter_that_was_pairable() {
        const t = make({});
        t.adapter.pairable = true;
        t.pairing.pair(t.device, "Speaker");
        tryCompare(t.pairing, "busy", false);
        compare(t.adapter.pairable, true);
    }

    function test_says_when_pairing_fails() {
        const t = make({ refuses: true });
        t.pairing.pair(t.device, "Speaker");
        tryCompare(t.pairing, "busy", false);
        verify(t.pairing.errorText.startsWith("Could not pair with Speaker."));
        compare(t.device.trusted, false);
        compare(t.adapter.pairable, false);
    }

    function test_says_when_connecting_fails() {
        const t = make({ paired: true, bonded: true, drops: 9 });
        t.pairing.connectTo(t.device, "Speaker");
        tryCompare(t.pairing, "busy", false);
        verify(t.pairing.errorText.startsWith("Could not connect to Speaker."));
    }

    function test_cancel_restores_the_adapter() {
        const t = make({});
        t.pairing.pair(t.device, "Speaker");
        t.pairing.cancel();
        compare(t.adapter.pairable, false);
        wait(20);
        compare(t.device.paired, false);
        compare(t.pairing.busy, false);
    }
}
