import QtQuick
import QtQuick.Dialogs
import Quickshell.Networking
import "../../../../components" as Components

// Everything Network shows, without a frame: three headlines (cable, Wi-Fi, Bluetooth),
// the list behind the chosen one, and the chosen row. NetworkWindow and NetworkPage host
// it; Ctrl+Enter asks the controller to swap them.
Item {
    id: rootNetworkBody

    required property QtObject theme
    required property QtObject service
    property string section: "wifi"
    property bool windowed: true
    // The page drives this; the window leaves it at rest (Hyprland animates windows).
    property Components.QreepEntrance entrance: Components.QreepEntrance {
        presence: 1
        slots: 4
    }

    readonly property QtObject nt: theme.modules.bar.network
    readonly property QtObject tokens: theme.modules.qyuiLook
    readonly property var headlines: [
        { id: "wired", caption: "cable", word: service.wiredWord() },
        { id: "wifi", caption: "Wi-Fi", word: service.wifiWord() },
        { id: "bluetooth", caption: "Bluetooth", word: service.bluetoothWord() }
    ]

    // Rows are keys (a network name, a device address), compared as one string. They
    // change only when the set or the order does, so a wobbling signal neither scrolls
    // the list back to the top nor rebuilds the button you are pressing.
    readonly property string keyText: JSON.stringify(keysFor(section))
    readonly property var keys: JSON.parse(keyText)
    property string chosenKey: ""
    readonly property string selectedKey: keys.indexOf(chosenKey) !== -1 ? chosenKey : (keys[0] || "")
    readonly property var selected: itemFor(selectedKey)
    readonly property string actionText: JSON.stringify(actionsFor(selected))

    // Who a password is being typed for. Never more than one of these.
    property var passwordTarget: null
    property var enterpriseTarget: null
    property bool showPassword: false
    readonly property bool asking: passwordTarget !== null || enterpriseTarget !== null

    signal closeRequested
    signal modeToggleRequested
    signal sectionRequested(string section)

    onSectionChanged: {
        chosenKey = "";
        clearForms();
    }

    Component.onCompleted: qrService.checkAvailability()
    Component.onDestruction: qrService.stopCameraScan()

    // --- what there is ------------------------------------------------------------------
    function keysFor(name) {
        if (name === "wired")
            return service.wiredAvailable ? [service.wiredDevice.name] : [];
        if (name === "wifi")
            return service.wifiEnabled ? service.wifiManagerNetworks().map(network => network.name) : [];
        if (!service.bluetoothEnabled)
            return [];

        // Connected, then paired, then nearby ones that have a name, then the rest.
        const rank = device => device.connected ? 0 : isPaired(device) ? 1 : device.deviceName ? 2 : 3;

        return service.bluetoothDevices.slice().sort((a, b) => rank(a) - rank(b) || service.deviceName(a).localeCompare(service.deviceName(b))).map(device => device.address);
    }

    function itemFor(key) {
        if (key.length === 0)
            return null;
        if (section === "wired")
            return service.wiredDevice;
        return section === "wifi" ? service.findWifiNetwork(key) : service.findBluetoothDevice(key);
    }

    function isPaired(device) {
        return device.paired || device.bonded;
    }

    function rowName(item) {
        if (!item)
            return "";
        return section === "bluetooth" ? service.deviceName(item) : item.name;
    }

    function rowSide(item) {
        if (!item)
            return "";
        if (section === "wired")
            return service.wiredWord();
        if (section === "wifi")
            return item.connected ? "connected" : item.known ? "saved" : item.security === WifiSecurityType.Open ? "open" : "";
        if (item.pairing)
            return "pairing";
        return item.connected ? (item.batteryAvailable ? service.normalizedPercent(item.battery) + "%" : "connected") : isPaired(item) ? "paired" : "";
    }

    function rowActive(item) {
        if (!item)
            return false;
        return section === "wired" ? service.wiredActive : item.connected;
    }

    function facts(item) {
        if (!item)
            return [];
        if (section === "wired")
            return [
                { label: "Address", value: service.wiredIp },
                { label: "Gateway", value: service.wiredGateway },
                { label: "DNS", value: service.wiredDns }
            ];
        if (section === "wifi")
            return [
                { label: "Signal", value: service.normalizedPercent(item.signalStrength) + "%" },
                { label: "Security", value: WifiSecurityType.toString(item.security) },
                { label: "Password", value: item.known ? "saved" : item.security === WifiSecurityType.Open ? "not needed" : "not saved" }
            ];

        const list = [{ label: "Address", value: item.address }];

        if (item.batteryAvailable)
            list.unshift({ label: "Battery", value: service.normalizedPercent(item.battery) + "%" });
        return list;
    }

    function stateLine(item) {
        if (!item)
            return "";
        if (section === "wired")
            return service.wiredActive ? "connected" : service.wiredWord();
        if (section === "wifi")
            return item.connected ? service.wifiStateText : item.known ? "saved, in range" : "in range";
        return item.pairing ? "pairing" : item.connected ? "connected" : isPaired(item) ? "paired, not connected" : "nearby";
    }

    function emptyText() {
        if (section === "wired")
            return "This computer has no network port right now.";
        if (section === "wifi") {
            if (!service.wifiHardwareEnabled)
                return "Wi-Fi is blocked by a hardware or airplane-mode switch.";
            if (!service.wifiEnabled)
                return "Wi-Fi is off. Turn it on above to look for networks.";
            return service.wifiScanning ? "Looking for networks…" : "No networks found. Try Scan again below.";
        }
        if (!service.bluetoothAvailable)
            return "This computer has no Bluetooth adapter.";
        if (!service.bluetoothEnabled)
            return "Bluetooth is off. Turn it on above.";
        return service.bluetoothDiscovering ? "Looking for devices…" : "No devices yet. Press Find devices below.";
    }

    readonly property string bluetoothError: section === "bluetooth" ? service.bluetoothPairing.errorText : ""
    readonly property string bluetoothStatus: section === "bluetooth" ? service.bluetoothPairing.statusText : ""
    readonly property bool failed: bluetoothError.length > 0 || service.wifiConnectionError.length > 0 || qrService.errorText.length > 0

    function statusLine() {
        return bluetoothError || bluetoothStatus || service.wifiConnectionError || qrService.errorText || service.wifiConnectionStatus || qrService.statusText || service.lastCopiedText || (section === "wifi" && service.wifiScanning ? "looking for networks" : section === "bluetooth" && service.bluetoothDiscovering ? "looking for devices" : " ");
    }

    // --- what you can do ----------------------------------------------------------------
    readonly property var actionLabels: ({
            "connect": "Connect",
            "disconnect": "Disconnect",
            "pair": "Pair",
            "cancelPair": "Cancel pairing",
            "restart": "Restart",
            "copy": "Copy password command",
            "forget": "Forget"
        })

    function actionsFor(item) {
        if (!item)
            return [];
        if (section === "wired")
            return ["restart"];

        const list = [];

        if (section === "wifi") {
            list.push(item.connected ? "disconnect" : "connect");
            if (item.known) {
                if (!service.isEnterprise(item) && item.security !== WifiSecurityType.Open)
                    list.push("copy");
                list.push("forget");
            }
            return list;
        }

        if (isPaired(item)) {
            list.push(item.connected ? "disconnect" : "connect", "forget");
        } else {
            // A device can connect without being paired. It still needs Pair to stay.
            list.push(item.pairing ? "cancelPair" : "pair");
            if (item.connected)
                list.push("disconnect");
        }
        return list;
    }

    function act(action) {
        const item = selected;

        if (!item)
            return;

        const bluetooth = section === "bluetooth";

        switch (action) {
        case "connect":
            if (bluetooth)
                service.connectBluetooth(item);
            else
                joinWifi(item);
            break;
        case "disconnect":
            if (bluetooth)
                service.disconnectBluetooth(item);
            else
                service.disconnectNetwork(item);
            break;
        case "pair":
            service.pairBluetooth(item);
            break;
        case "cancelPair":
            service.cancelBluetoothPairing(item);
            break;
        case "restart":
            service.restartWired();
            break;
        case "copy":
            service.copyPasswordCommand(item.name);
            break;
        case "forget":
            if (bluetooth)
                service.forgetBluetooth(item);
            else
                service.forgetNetwork(item);
            break;
        }
    }

    function choose(key) {
        if (key === selectedKey)
            return;

        clearForms();
        clearMessages();
        chosenKey = key;
    }

    function chooseBy(step) {
        const next = keys.indexOf(selectedKey) + step;

        if (next >= 0 && next < keys.length) {
            choose(keys[next]);
            list.positionViewAtIndex(next, ListView.Contain);
        }
    }

    function sectionBy(step) {
        const index = headlines.findIndex(item => item.id === section);

        sectionRequested(headlines[(index + step + headlines.length) % headlines.length].id);
    }

    function clearMessages() {
        service.clearWifiConnectionMessage();
        service.bluetoothPairing.clearMessage();
        service.lastCopiedText = "";
        qrService.clearMessage();
    }

    // Saved and open networks connect at once. The rest ask first, and so does a saved
    // one whose password was just refused.
    function joinWifi(network) {
        if (!network || network.connected || service.wifiConnectionBusy)
            return;

        clearMessages();

        if (network.security === WifiSecurityType.Open || (network.known && service.failedWifiName !== network.name)) {
            service.connectWifi(network, "");
            return;
        }

        clearForms();
        if (service.isEnterprise(network)) {
            enterpriseTarget = network;
            enterpriseForm.begin();
        } else {
            passwordTarget = network;
            passwordField.focusField();
        }
    }

    function submitPassword() {
        const target = passwordTarget;
        const password = passwordField.value;

        if (!target || password.length === 0 || service.wifiConnectionBusy)
            return;

        clearForms();
        service.connectWifi(target, password);
    }

    function clearForms() {
        passwordTarget = null;
        enterpriseTarget = null;
        showPassword = false;
        passwordField.value = "";
        enterpriseForm.reset();
    }

    function connectQrCredentials(credentials) {
        const network = service.findWifiNetwork(credentials.ssid);

        if (!network) {
            qrService.statusText = "";
            qrService.errorText = credentials.hidden
                ? "The hidden network “" + credentials.ssid + "” is not in the list yet, so it cannot be joined."
                : "“" + credentials.ssid + "” is not in range right now. Scan again and retry.";
            return;
        }

        chosenKey = network.name;

        if (network.connected) {
            qrService.errorText = "";
            qrService.statusText = "Already connected to “" + credentials.ssid + "”.";
            return;
        }

        service.connectWifi(network, credentials.security === "nopass" ? "" : credentials.password);
    }

    WifiQrService {
        id: qrService

        onCredentialsReady: credentials => rootNetworkBody.connectQrCredentials(credentials)
    }

    FileDialog {
        id: qrImageDialog

        title: "Choose a Wi-Fi QR image"
        fileMode: FileDialog.OpenFile
        nameFilters: ["Images (*.png *.jpg *.jpeg *.webp *.bmp *.gif)", "All files (*)"]

        onAccepted: qrService.decodeImage(decodeURIComponent(String(selectedFile).replace(/^file:\/\//, "")))
    }

    // --- keys -----------------------------------------------------------------------------
    Shortcut {
        sequences: ["Ctrl+Return", "Ctrl+Enter"]
        context: Qt.WindowShortcut
        onActivated: rootNetworkBody.modeToggleRequested()
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        onActivated: {
            if (qrService.cameraScanning)
                qrService.stopCameraScan();
            else if (rootNetworkBody.asking)
                rootNetworkBody.clearForms();
            else
                rootNetworkBody.closeRequested();
        }
    }

    // While a form is open, Tab moves between its fields and Enter sends it.
    Shortcut {
        sequence: "Tab"
        context: Qt.WindowShortcut
        enabled: !rootNetworkBody.asking
        onActivated: rootNetworkBody.sectionBy(1)
    }

    Shortcut {
        sequence: "Backtab"
        context: Qt.WindowShortcut
        enabled: !rootNetworkBody.asking
        onActivated: rootNetworkBody.sectionBy(-1)
    }

    Shortcut {
        sequence: "Down"
        context: Qt.WindowShortcut
        enabled: !rootNetworkBody.asking
        onActivated: rootNetworkBody.chooseBy(1)
    }

    Shortcut {
        sequence: "Up"
        context: Qt.WindowShortcut
        enabled: !rootNetworkBody.asking
        onActivated: rootNetworkBody.chooseBy(-1)
    }

    // Enter only ever connects. Letting go of a network takes a click.
    Shortcut {
        sequences: ["Return", "Enter"]
        context: Qt.WindowShortcut
        enabled: !rootNetworkBody.asking
        onActivated: {
            const first = JSON.parse(rootNetworkBody.actionText)[0];

            if (first === "connect" || first === "pair")
                rootNetworkBody.act(first);
        }
    }

    component Heading: Text {
        color: rootNetworkBody.nt.secondaryTextColor
        font.pixelSize: rootNetworkBody.nt.headingPixelSize
        font.weight: Font.DemiBold
        font.letterSpacing: 1.5
    }

    component Card: Rectangle {
        radius: rootNetworkBody.nt.cardRadius
        color: rootNetworkBody.nt.cardColor
        border.width: 1
        border.color: rootNetworkBody.nt.borderColor
    }

    // --- the headlines: how each one is, click to see behind it ---------------------------
    Column {
        id: header

        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 10
        opacity: rootNetworkBody.entrance.shown(0)
        transform: Translate {
            y: -rootNetworkBody.entrance.rise(0) / 2
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: rootNetworkBody.nt.headlineGap

            Repeater {
                // Fixed ids, so a changing word does not rebuild its own headline.
                model: ["wired", "wifi", "bluetooth"]

                Column {
                    id: headline

                    required property string modelData
                    readonly property var info: rootNetworkBody.headlines.find(item => item.id === modelData)
                    readonly property bool active: rootNetworkBody.section === modelData

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.min(implicitWidth, rootNetworkBody.nt.headlineWidth)
                        text: headline.info.word
                        textFormat: Text.PlainText
                        color: headline.active ? rootNetworkBody.nt.activeColor : headlineMouse.containsMouse ? rootNetworkBody.nt.primaryTextColor : rootNetworkBody.nt.secondaryTextColor
                        font.pixelSize: rootNetworkBody.nt.headlinePixelSize
                        font.weight: Font.Light
                        elide: Text.ElideRight

                        // The whole headline: the word and, by the margin, its name under it.
                        MouseArea {
                            id: headlineMouse

                            anchors.fill: parent
                            anchors.margins: -12
                            anchors.bottomMargin: -28
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: rootNetworkBody.sectionRequested(headline.modelData)
                        }

                        Behavior on color {
                            ColorAnimation {
                                duration: 200
                            }
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: headline.info.caption
                        color: rootNetworkBody.nt.secondaryTextColor
                        font.pixelSize: rootNetworkBody.nt.smallPixelSize
                        bottomPadding: 5
                    }

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: headline.active ? 22 : 0
                        height: 3
                        radius: 1.5
                        color: rootNetworkBody.nt.activeColor

                        Behavior on width {
                            NumberAnimation {
                                duration: 240
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(implicitWidth, rootNetworkBody.width)
            text: rootNetworkBody.statusLine()
            textFormat: Text.PlainText
            color: rootNetworkBody.failed ? rootNetworkBody.nt.errorTextColor : qrService.cameraSuccess ? rootNetworkBody.nt.successTextColor : rootNetworkBody.nt.faintTextColor
            font.pixelSize: rootNetworkBody.nt.smallPixelSize
            elide: Text.ElideRight
        }
    }

    // --- the list -------------------------------------------------------------------------
    Card {
        id: listCard

        anchors {
            left: parent.left
            top: header.bottom
            bottom: footer.top
            topMargin: rootNetworkBody.nt.sectionSpacing
            bottomMargin: rootNetworkBody.nt.sectionSpacing
        }
        width: Math.round((parent.width - rootNetworkBody.nt.sectionSpacing) * 0.46)
        opacity: rootNetworkBody.entrance.shown(1)
        scale: rootNetworkBody.entrance.scale(1)
        transform: Translate {
            y: rootNetworkBody.entrance.rise(1)
        }

        Item {
            id: listTop

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: rootNetworkBody.nt.cardPadding
            }
            height: rootNetworkBody.tokens.switchHeight

            Heading {
                anchors.verticalCenter: parent.verticalCenter
                text: rootNetworkBody.section === "wired" ? "PORT" : rootNetworkBody.section === "wifi" ? "NETWORKS" : "DEVICES"
            }

            Components.QySwitch {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: rootNetworkBody.section !== "wired"
                enabled: rootNetworkBody.section === "wifi" ? rootNetworkBody.service.wifiHardwareEnabled : rootNetworkBody.service.bluetoothAvailable
                opacity: enabled ? 1 : 0.45
                tokens: rootNetworkBody.tokens
                checked: rootNetworkBody.section === "wifi" ? rootNetworkBody.service.wifiEnabled : rootNetworkBody.service.bluetoothEnabled
                onToggled: {
                    if (rootNetworkBody.section === "wifi")
                        rootNetworkBody.service.toggleWifiEnabled();
                    else
                        rootNetworkBody.service.toggleBluetoothEnabled();
                }
            }
        }

        Text {
            anchors.centerIn: parent
            width: parent.width - rootNetworkBody.nt.cardPadding * 4
            visible: rootNetworkBody.keys.length === 0
            text: rootNetworkBody.emptyText()
            color: rootNetworkBody.nt.secondaryTextColor
            font.pixelSize: rootNetworkBody.nt.bodyPixelSize
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
        }

        ListView {
            id: list

            anchors {
                left: parent.left
                right: parent.right
                top: listTop.bottom
                bottom: parent.bottom
                margins: 14
            }
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: rootNetworkBody.keys

            Components.QyGlide {
                parent: list.contentItem
                z: -1
                visible: rootNetworkBody.keys.length > 0
                tokens: rootNetworkBody.tokens
                width: list.width
                rowHeight: rootNetworkBody.nt.listRowHeight
                targetY: Math.max(0, rootNetworkBody.keys.indexOf(rootNetworkBody.selectedKey)) * rootNetworkBody.nt.listRowHeight
            }

            delegate: Item {
                id: row

                required property string modelData
                readonly property var entry: rootNetworkBody.itemFor(modelData)
                readonly property bool current: modelData === rootNetworkBody.selectedKey
                readonly property bool active: rootNetworkBody.rowActive(entry)

                width: ListView.view.width
                height: rootNetworkBody.nt.listRowHeight

                Text {
                    id: rowIcon

                    x: 14
                    width: 34
                    anchors.verticalCenter: parent.verticalCenter
                    text: rootNetworkBody.section === "wired" ? rootNetworkBody.service.wiredIcon : rootNetworkBody.section === "wifi" ? rootNetworkBody.service.signalIcon(row.entry) : "󰂯"
                    color: row.active ? rootNetworkBody.nt.activeColor : rootNetworkBody.nt.secondaryTextColor
                    font.family: rootNetworkBody.theme.iconFontFamily
                    font.pixelSize: rootNetworkBody.nt.iconPixelSize
                }

                Text {
                    anchors {
                        left: rowIcon.right
                        right: rowSideText.left
                        rightMargin: 12
                        verticalCenter: parent.verticalCenter
                    }
                    text: rootNetworkBody.rowName(row.entry)
                    textFormat: Text.PlainText
                    color: row.current || row.active || rowMouse.containsMouse ? rootNetworkBody.nt.primaryTextColor : rootNetworkBody.nt.secondaryTextColor
                    font.pixelSize: rootNetworkBody.nt.bodyPixelSize + 1
                    font.weight: row.current ? Font.DemiBold : Font.Normal
                    elide: Text.ElideRight
                }

                Text {
                    id: rowSideText

                    anchors {
                        right: parent.right
                        rightMargin: 14
                        verticalCenter: parent.verticalCenter
                    }
                    text: rootNetworkBody.rowSide(row.entry)
                    color: row.active ? rootNetworkBody.nt.activeColor : rootNetworkBody.nt.faintTextColor
                    font.pixelSize: rootNetworkBody.nt.smallPixelSize
                }

                MouseArea {
                    id: rowMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: rootNetworkBody.choose(row.modelData)
                    onDoubleClicked: {
                        const first = JSON.parse(rootNetworkBody.actionText)[0];

                        if (first === "connect" || first === "pair")
                            rootNetworkBody.act(first);
                    }
                }
            }
        }
    }

    // --- the chosen one ---------------------------------------------------------------------
    Card {
        anchors {
            left: listCard.right
            right: parent.right
            top: listCard.top
            bottom: listCard.bottom
            leftMargin: rootNetworkBody.nt.sectionSpacing
        }
        opacity: rootNetworkBody.entrance.shown(2)
        scale: rootNetworkBody.entrance.scale(2)
        transform: Translate {
            y: rootNetworkBody.entrance.rise(2)
        }

        // The sign-in form with everything open can be taller than a small window.
        Flickable {
            anchors.fill: parent
            anchors.margins: rootNetworkBody.nt.cardPadding
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: width
            contentHeight: detail.implicitHeight

            Column {
                id: detail

                width: parent.width
                spacing: rootNetworkBody.nt.groupSpacing

                Column {
                    width: parent.width
                    spacing: 4

                    Text {
                        width: parent.width
                        text: rootNetworkBody.selected ? rootNetworkBody.rowName(rootNetworkBody.selected) : "Nothing chosen"
                        textFormat: Text.PlainText
                        color: rootNetworkBody.selected ? rootNetworkBody.nt.primaryTextColor : rootNetworkBody.nt.faintTextColor
                        font.pixelSize: rootNetworkBody.nt.namePixelSize
                        font.weight: Font.Light
                        elide: Text.ElideRight
                    }

                    Text {
                        width: parent.width
                        text: rootNetworkBody.stateLine(rootNetworkBody.selected)
                        color: rootNetworkBody.rowActive(rootNetworkBody.selected) ? rootNetworkBody.nt.activeColor : rootNetworkBody.nt.faintTextColor
                        font.pixelSize: rootNetworkBody.nt.smallPixelSize
                        elide: Text.ElideRight
                    }
                }

                Column {
                    width: parent.width
                    visible: !rootNetworkBody.asking && rootNetworkBody.selected !== null
                    spacing: 10

                    Repeater {
                        model: rootNetworkBody.facts(rootNetworkBody.selected)

                        Row {
                            id: fact

                            required property var modelData

                            width: detail.width

                            Text {
                                id: factLabel

                                width: rootNetworkBody.nt.fieldLabelWidth
                                text: fact.modelData.label
                                color: rootNetworkBody.nt.faintTextColor
                                font.pixelSize: rootNetworkBody.nt.bodyPixelSize
                            }

                            Text {
                                width: fact.width - factLabel.width
                                text: fact.modelData.value
                                textFormat: Text.PlainText
                                color: rootNetworkBody.nt.primaryTextColor
                                font.pixelSize: rootNetworkBody.nt.bodyPixelSize
                                wrapMode: Text.Wrap
                            }
                        }
                    }
                }

                Flow {
                    width: parent.width
                    visible: !rootNetworkBody.asking
                    spacing: 8

                    Repeater {
                        model: JSON.parse(rootNetworkBody.actionText)

                        Components.QyButton {
                            required property string modelData

                            tokens: rootNetworkBody.tokens
                            text: rootNetworkBody.actionLabels[modelData]
                            checked: modelData === "connect" || modelData === "pair"
                            enabled: rootNetworkBody.section !== "wifi" || !rootNetworkBody.service.wifiConnectionBusy
                            onClicked: rootNetworkBody.act(modelData)
                        }
                    }
                }

                Column {
                    width: parent.width
                    visible: rootNetworkBody.passwordTarget !== null
                    spacing: 10

                    NetworkField {
                        id: passwordField

                        theme: rootNetworkBody.theme
                        label: "Password"
                        secret: !rootNetworkBody.showPassword
                        onAccepted: rootNetworkBody.submitPassword()
                    }

                    Row {
                        anchors.right: parent.right
                        spacing: 8

                        Components.QyButton {
                            tokens: rootNetworkBody.tokens
                            text: rootNetworkBody.showPassword ? "Hide password" : "Show password"
                            onClicked: rootNetworkBody.showPassword = !rootNetworkBody.showPassword
                        }

                        Components.QyButton {
                            tokens: rootNetworkBody.tokens
                            text: "Cancel"
                            onClicked: rootNetworkBody.clearForms()
                        }

                        Components.QyButton {
                            tokens: rootNetworkBody.tokens
                            text: "Connect"
                            checked: true
                            enabled: passwordField.value.length > 0 && !rootNetworkBody.service.wifiConnectionBusy
                            onClicked: rootNetworkBody.submitPassword()
                        }
                    }
                }

                WifiEnterpriseForm {
                    id: enterpriseForm

                    visible: rootNetworkBody.enterpriseTarget !== null
                    theme: rootNetworkBody.theme
                    networkName: rootNetworkBody.enterpriseTarget ? rootNetworkBody.enterpriseTarget.name : ""
                    busy: rootNetworkBody.service.wifiConnectionBusy

                    onCancelled: rootNetworkBody.clearForms()
                    onSubmitted: form => {
                        const target = rootNetworkBody.enterpriseTarget;

                        rootNetworkBody.enterpriseTarget = null;
                        rootNetworkBody.service.connectEnterprise(target, form);
                    }
                }
            }
        }
    }

    // --- the footer ---------------------------------------------------------------------------
    Column {
        id: footer

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        spacing: 12
        opacity: rootNetworkBody.entrance.shown(3)

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8

            Components.QyButton {
                visible: rootNetworkBody.section === "wired"
                tokens: rootNetworkBody.tokens
                text: "Refresh"
                onClicked: rootNetworkBody.service.refreshWiredDetails()
            }

            Components.QyButton {
                visible: rootNetworkBody.section === "wifi"
                enabled: rootNetworkBody.service.wifiEnabled && rootNetworkBody.service.wifiDevice !== null
                tokens: rootNetworkBody.tokens
                text: "Scan again"
                onClicked: rootNetworkBody.service.forceWifiRescan()
            }

            Components.QyButton {
                visible: rootNetworkBody.section === "bluetooth"
                enabled: rootNetworkBody.service.bluetoothEnabled
                tokens: rootNetworkBody.tokens
                text: rootNetworkBody.service.bluetoothDiscovering ? "Stop looking" : "Find devices"
                onClicked: rootNetworkBody.service.toggleBluetoothDiscovery()
            }

            // The camera preview and the file dialog are windows of their own. They would
            // open underneath the full-screen page, so QR codes live in the window.
            Components.QyButton {
                visible: rootNetworkBody.section === "wifi" && rootNetworkBody.windowed && qrService.cameraAvailable
                enabled: rootNetworkBody.service.wifiEnabled && !qrService.imageDecoding
                tokens: rootNetworkBody.tokens
                text: qrService.cameraScanning ? "Stop the camera" : "Scan a QR code"
                onClicked: {
                    if (qrService.cameraScanning)
                        qrService.stopCameraScan();
                    else
                        qrService.startCameraScan();
                }
            }

            Components.QyButton {
                visible: rootNetworkBody.section === "wifi" && rootNetworkBody.windowed && qrService.imageDecoderAvailable
                enabled: rootNetworkBody.service.wifiEnabled && !qrService.cameraScanning && !qrService.imageDecoding
                tokens: rootNetworkBody.tokens
                text: qrService.imageDecoding ? "Reading the image" : "QR from an image"
                onClicked: qrImageDialog.open()
            }

            Components.QyButton {
                visible: rootNetworkBody.section === "wifi" && !rootNetworkBody.windowed && (qrService.cameraAvailable || qrService.imageDecoderAvailable)
                tokens: rootNetworkBody.tokens
                text: "QR codes, in the window"
                onClicked: rootNetworkBody.modeToggleRequested()
            }

            Components.QyButton {
                tokens: rootNetworkBody.tokens
                text: rootNetworkBody.windowed ? "⤢  Full screen" : "⤡  Window"
                onClicked: rootNetworkBody.modeToggleRequested()
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Tab cable, Wi-Fi, Bluetooth   ↑↓ choose   Enter connect   Ctrl+Enter " + (rootNetworkBody.windowed ? "full screen" : "window") + "   Esc close"
            color: rootNetworkBody.nt.faintTextColor
            font.pixelSize: rootNetworkBody.nt.smallPixelSize
        }
    }
}
