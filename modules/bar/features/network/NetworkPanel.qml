import QtQuick
import Quickshell
import "../../../../components" as Components

// The popup under the pill: the cable, Wi-Fi and Bluetooth, each with its switch, and
// what you already know one click away. Anything new (a password, pairing, a QR code)
// belongs to the Network window.
PopupWindow {
    id: rootNetworkPanel

    required property QtObject theme
    required property QtObject service
    required property Item anchorItem
    readonly property QtObject nt: theme.modules.bar.network
    readonly property QtObject tokens: theme.modules.qyuiLook

    // Strings on purpose: a list of names changes only when the names do, so a signal
    // that wobbles does not rebuild the row under the pointer.
    readonly property string savedNames: JSON.stringify(service.wifiManagerNetworks().filter(network => network.known && !network.connected).slice(0, nt.panelWifiShown).map(network => network.name))
    readonly property string pairedAddresses: JSON.stringify(service.bluetoothEnabled ? service.pairedBluetoothDevices().sort((a, b) => Number(b.connected) - Number(a.connected)).slice(0, nt.panelBluetoothShown).map(device => device.address) : [])

    signal moreRequested(string section)

    anchor {
        item: rootNetworkPanel.anchorItem
        rect.x: rootNetworkPanel.anchorItem.width - rootNetworkPanel.width
        rect.y: rootNetworkPanel.theme.modules.bar.popupY(rootNetworkPanel.anchorItem.height, rootNetworkPanel.height, rootNetworkPanel.nt.panelTopOffset)
    }

    implicitWidth: nt.panelWidth
    implicitHeight: content.implicitHeight + nt.panelPadding * 2
    color: "transparent"
    grabFocus: true
    visible: false

    onVisibleChanged: {
        if (visible) {
            service.refreshWiredDetails();
            service.scanWifi();
        }
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        enabled: rootNetworkPanel.visible
        onActivated: rootNetworkPanel.visible = false
    }

    Rectangle {
        anchors.fill: parent
        radius: rootNetworkPanel.nt.panelRadius
        color: rootNetworkPanel.nt.panelColor
        border.width: 1
        border.color: rootNetworkPanel.nt.borderColor

        Column {
            id: content

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: rootNetworkPanel.nt.panelPadding
            }
            spacing: 10

            NetworkKindRow {
                theme: rootNetworkPanel.theme
                onClicked: rootNetworkPanel.moreRequested("wired")
                icon: rootNetworkPanel.service.wiredIcon
                active: rootNetworkPanel.service.wiredActive
                value: rootNetworkPanel.service.wiredWord()
                label: "Cable" + (rootNetworkPanel.service.wiredActive && rootNetworkPanel.service.wiredIp !== "--" ? "  ·  " + rootNetworkPanel.service.wiredIp : "")
            }

            Column {
                width: parent.width

                NetworkKindRow {
                    theme: rootNetworkPanel.theme
                    onClicked: rootNetworkPanel.moreRequested("wifi")
                    icon: rootNetworkPanel.service.wifiIcon
                    active: rootNetworkPanel.service.wifiConnected
                    value: rootNetworkPanel.service.wifiWord()
                    label: "Wi-Fi" + (rootNetworkPanel.service.wifiConnected ? "  ·  " + rootNetworkPanel.service.wifiSignal + "%" : "")
                    switchable: true
                    switchEnabled: rootNetworkPanel.service.wifiHardwareEnabled
                    on: rootNetworkPanel.service.wifiEnabled
                    onSwitched: rootNetworkPanel.service.toggleWifiEnabled()
                }

                Repeater {
                    model: JSON.parse(rootNetworkPanel.savedNames)

                    NetworkKnownRow {
                        required property string modelData
                        readonly property var network: rootNetworkPanel.service.findWifiNetwork(modelData)

                        nt: rootNetworkPanel.nt
                        name: modelData
                        side: network ? rootNetworkPanel.service.normalizedPercent(network.signalStrength) + "%" : ""
                        enabled: !rootNetworkPanel.service.wifiConnectionBusy
                        // Its password was just refused: only the window can ask for a new one.
                        onClicked: {
                            if (rootNetworkPanel.service.failedWifiName === modelData)
                                rootNetworkPanel.moreRequested("wifi");
                            else
                                rootNetworkPanel.service.connectWifi(network, "");
                        }
                    }
                }

                Text {
                    x: 34
                    width: parent.width - x
                    visible: text.length > 0
                    topPadding: 4
                    text: rootNetworkPanel.service.wifiConnectionError || rootNetworkPanel.service.wifiConnectionStatus
                    textFormat: Text.PlainText
                    color: rootNetworkPanel.service.wifiConnectionError.length > 0 ? rootNetworkPanel.nt.errorTextColor : rootNetworkPanel.nt.secondaryTextColor
                    font.pixelSize: rootNetworkPanel.nt.smallPixelSize
                    wrapMode: Text.Wrap
                }
            }

            Column {
                width: parent.width

                NetworkKindRow {
                    theme: rootNetworkPanel.theme
                    onClicked: rootNetworkPanel.moreRequested("bluetooth")
                    icon: rootNetworkPanel.service.bluetoothIcon
                    active: rootNetworkPanel.service.bluetoothConnected
                    value: rootNetworkPanel.service.bluetoothWord()
                    label: "Bluetooth"
                    switchable: true
                    switchEnabled: rootNetworkPanel.service.bluetoothAvailable
                    on: rootNetworkPanel.service.bluetoothEnabled
                    onSwitched: rootNetworkPanel.service.toggleBluetoothEnabled()
                }

                Repeater {
                    model: JSON.parse(rootNetworkPanel.pairedAddresses)

                    NetworkKnownRow {
                        required property string modelData
                        readonly property var device: rootNetworkPanel.service.findBluetoothDevice(modelData)

                        nt: rootNetworkPanel.nt
                        name: rootNetworkPanel.service.deviceName(device)
                        side: device && device.batteryAvailable ? rootNetworkPanel.service.normalizedPercent(device.battery) + "%" : ""
                        connected: device !== null && device.connected
                        onClicked: {
                            if (connected)
                                rootNetworkPanel.service.disconnectBluetooth(device);
                            else
                                rootNetworkPanel.service.connectBluetooth(device);
                        }
                    }
                }
            }

            Components.QyButton {
                anchors.horizontalCenter: parent.horizontalCenter
                tokens: rootNetworkPanel.tokens
                text: "All networks and devices"
                onClicked: rootNetworkPanel.moreRequested("wifi")
            }
        }
    }
}
