import QtQuick

// The network pill's hover card: what carries the traffic now, large; then one line
// each for the cable, Wi-Fi (with its signal as bars) and Bluetooth (with each
// connected device and its battery). Everything comes from NetworkService.
Column {
    id: rootNetworkTooltip

    required property QtObject nt
    required property QtObject service
    required property string iconFont

    // The address the cable got; Wi-Fi shows its signal instead.
    readonly property string wiredAddress: service.wiredIp !== "--" ? String(service.wiredIp).split("/")[0] : ""
    readonly property bool online: service.wiredActive || service.wifiConnected

    spacing: 12
    width: nt.tooltipWidth

    // --- what carries the traffic ------------------------------------------------------
    Column {
        width: parent.width
        spacing: 3

        Text {
            width: parent.width
            text: rootNetworkTooltip.service.wiredActive ? "Wired" : rootNetworkTooltip.service.wifiConnected ? rootNetworkTooltip.service.activeWifi.name : "Offline"
            textFormat: Text.PlainText
            color: rootNetworkTooltip.online ? rootNetworkTooltip.nt.tooltipTextColor : rootNetworkTooltip.nt.tooltipWarningColor
            font.pixelSize: rootNetworkTooltip.nt.tooltipNumberPixelSize
            font.weight: Font.Light
            elide: Text.ElideRight
        }

        Text {
            width: parent.width
            text: rootNetworkTooltip.heroLine()
            textFormat: Text.PlainText
            color: rootNetworkTooltip.heroWarning() ? rootNetworkTooltip.nt.tooltipWarningColor : rootNetworkTooltip.nt.tooltipDimColor
            font.pixelSize: rootNetworkTooltip.nt.tooltipBodyPixelSize
            elide: Text.ElideRight
        }
    }

    // --- one line each --------------------------------------------------------------------
    Column {
        width: parent.width
        spacing: 8

        NetworkTooltipLine {
            nt: rootNetworkTooltip.nt
            iconFont: rootNetworkTooltip.iconFont
            icon: rootNetworkTooltip.service.wiredIcon
            active: rootNetworkTooltip.service.wiredActive
            label: "Cable"
            value: rootNetworkTooltip.wiredValue()
        }

        NetworkTooltipLine {
            nt: rootNetworkTooltip.nt
            iconFont: rootNetworkTooltip.iconFont
            icon: rootNetworkTooltip.service.wifiIcon
            active: rootNetworkTooltip.service.wifiConnected
            label: "Wi-Fi"
            value: rootNetworkTooltip.service.wifiConnected ? rootNetworkTooltip.service.activeWifi.name : rootNetworkTooltip.service.wifiStateText
            bars: rootNetworkTooltip.service.wifiConnected ? rootNetworkTooltip.service.wifiSignal : -1
        }

        NetworkTooltipLine {
            nt: rootNetworkTooltip.nt
            iconFont: rootNetworkTooltip.iconFont
            icon: rootNetworkTooltip.service.bluetoothIcon
            active: rootNetworkTooltip.service.bluetoothConnected
            label: "Bluetooth"
            value: rootNetworkTooltip.service.bluetoothConnected ? rootNetworkTooltip.service.connectedBluetoothDevices.length + (rootNetworkTooltip.service.connectedBluetoothDevices.length === 1 ? " device" : " devices") : rootNetworkTooltip.service.bluetoothStateText
        }

        // Each connected device, under Bluetooth, with its battery when it tells.
        Repeater {
            model: rootNetworkTooltip.service.connectedBluetoothDevices

            Item {
                id: device

                required property var modelData

                readonly property int battery: modelData.batteryAvailable ? rootNetworkTooltip.service.normalizedPercent(modelData.battery) : -1

                width: rootNetworkTooltip.width
                height: 16

                Text {
                    x: rootNetworkTooltip.nt.tooltipIconColumn
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - x - batteryRow.width - 12
                    text: device.modelData.name || device.modelData.deviceName || device.modelData.address || "Unknown device"
                    textFormat: Text.PlainText
                    color: rootNetworkTooltip.nt.tooltipDimColor
                    font.pixelSize: rootNetworkTooltip.nt.tooltipSmallPixelSize + 1
                    elide: Text.ElideRight
                }

                Row {
                    id: batteryRow

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    visible: device.battery >= 0
                    spacing: 6

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 34
                        height: 6
                        radius: 3
                        color: rootNetworkTooltip.nt.tooltipTrackColor

                        Rectangle {
                            width: parent.width * Math.max(0, device.battery) / 100
                            height: parent.height
                            radius: 3
                            color: device.battery <= 20 ? rootNetworkTooltip.nt.tooltipWarningColor : rootNetworkTooltip.nt.tooltipAccentColor
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: device.battery + "%"
                        color: rootNetworkTooltip.nt.tooltipDimColor
                        font.pixelSize: rootNetworkTooltip.nt.tooltipSmallPixelSize
                    }
                }
            }
        }
    }

    Text {
        text: "Click: networks, Bluetooth and the cable"
        color: rootNetworkTooltip.nt.tooltipFaintColor
        font.pixelSize: rootNetworkTooltip.nt.tooltipSmallPixelSize
    }

    // --- wording --------------------------------------------------------------------------
    function heroLine() {
        if (service.wiredActive) {
            const bits = [];

            if (service.wiredDevice.linkSpeed > 0)
                bits.push(speedText(service.wiredDevice.linkSpeed));
            if (wiredAddress.length > 0)
                bits.push(wiredAddress);
            if (service.wifiConnected)
                bits.push("Wi-Fi also on " + service.activeWifi.name);
            return bits.length > 0 ? bits.join("  ·  ") : "connected";
        }
        if (service.wifiConnected)
            return service.wifiSignal + "% signal  ·  " + service.wifiStateText;
        return service.wifiEnabled ? "no cable, and Wi-Fi has no network" : "no cable, and Wi-Fi is off";
    }

    // Connected, but the internet is not all there: a portal, limited, or none.
    function heroWarning() {
        if (!online)
            return true;
        return !service.wiredActive && service.wifiStateText !== "connected";
    }

    function wiredValue() {
        if (!service.wiredAvailable)
            return "no port";
        if (!service.wiredActive)
            return "unplugged";
        return service.wiredDevice.linkSpeed > 0 ? speedText(service.wiredDevice.linkSpeed) : "connected";
    }

    function speedText(megabits) {
        return megabits >= 1000 ? (megabits / 1000) + " Gb/s" : megabits + " Mb/s";
    }
}
