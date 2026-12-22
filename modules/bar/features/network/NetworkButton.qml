import QtQuick
import Quickshell
import Quickshell.Widgets
import "../../../../components" as Components

Components.QreepModule {
    id: rootNetworkButton

    required property QtObject service

    tooltipTitle: rootNetworkButton.service.tooltipTitle
    tooltipContent: rootNetworkButton.service.tooltipContent
    tooltipStyle: rootNetworkButton.service.wifiConnected || rootNetworkButton.service.wiredActive ? "normal" : "warning"

    // Shown instead of the text above when the bar passes it on.
    readonly property Component tooltipBody: NetworkTooltip {
        nt: rootNetworkButton.theme.modules.bar.network
        service: rootNetworkButton.service
        iconFont: rootNetworkButton.theme.iconFontFamily
    }

    // The cable's address comes from nmcli, not from Quickshell; read it on hover.
    Connections {
        target: rootNetworkButton

        function onTooltipShowRequested() {
            rootNetworkButton.service.refreshWiredDetails();
        }
    }

    Row {
        id: networkContent

        spacing: rootNetworkButton.theme.modules.bar.network.buttonContentSpacing

        NetworkStatusIcon {
            theme: rootNetworkButton.theme
            iconName: rootNetworkButton.service.wiredIcon
            active: rootNetworkButton.service.wiredActive
        }

        NetworkStatusIcon {
            theme: rootNetworkButton.theme
            iconName: rootNetworkButton.service.wifiIcon
            active: rootNetworkButton.service.wifiConnected
        }

        NetworkStatusIcon {
            theme: rootNetworkButton.theme
            iconName: rootNetworkButton.service.bluetoothIcon
            active: rootNetworkButton.service.bluetoothConnected
        }
    }
}
