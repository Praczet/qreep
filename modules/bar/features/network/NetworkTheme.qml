import QtQuick

QtObject {
    id: rootNetworkTheme

    required property QtObject qreep

    readonly property int buttonIconPixelSize: 22
    readonly property int buttonContentSpacing: 8
    readonly property color activeColor: qreep.primary
    readonly property color inactiveColor: qreep.on_surface_variant
    readonly property real inactiveOpacity: 0.35
    readonly property real activeOpacity: 1.0

    // Hover card: what carries the traffic, then cable, Wi-Fi and Bluetooth.
    readonly property int tooltipWidth: 320
    readonly property int tooltipIconColumn: 26
    readonly property int tooltipNumberPixelSize: 26
    readonly property int tooltipBodyPixelSize: 13
    readonly property int tooltipSmallPixelSize: 11
    readonly property color tooltipTextColor: qreep.on_surface
    readonly property color tooltipDimColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.66)
    readonly property color tooltipFaintColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.4)
    readonly property color tooltipTrackColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.16)
    readonly property color tooltipAccentColor: qreep.primary
    readonly property color tooltipWarningColor: qreep.warningColor

    // --- the popup under the pill ---------------------------------------------------------
    readonly property int panelWidth: 400
    readonly property int panelTopOffset: 8
    readonly property int panelPadding: 22
    readonly property int panelRadius: 24
    readonly property int panelRowHeight: 36
    readonly property int panelWifiShown: 4
    readonly property int panelBluetoothShown: 5

    // --- the window, or the full-screen page (Ctrl+Enter) -----------------------------------
    readonly property string mode: qreep.config.choice("network.mode", "window", ["window", "page"])
    // Arriving and leaving. Linear: QreepEntrance shapes each piece with its own curve.
    readonly property int enterDuration: 680
    readonly property int exitDuration: 700
    readonly property int windowWidth: 1120
    readonly property int windowHeight: 800
    readonly property int windowRadius: 14
    readonly property int pageWidth: 1360
    readonly property int pageHeight: 920
    readonly property int windowPadding: 24
    readonly property int sectionSpacing: 20
    readonly property int cardRadius: 28
    readonly property int cardPadding: 26
    readonly property int headlineGap: 64
    readonly property int headlineWidth: 280
    readonly property int listRowHeight: 48
    readonly property int groupSpacing: 18
    readonly property int fieldLabelWidth: 120

    readonly property int headlinePixelSize: 34
    readonly property int namePixelSize: 28
    readonly property int bodyPixelSize: 14
    readonly property int smallPixelSize: 13
    readonly property int headingPixelSize: 12
    readonly property int iconPixelSize: 19

    readonly property color panelColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.96)
    readonly property color scrimColor: Qt.rgba(qreep.background.r, qreep.background.g, qreep.background.b, 0.62)
    // A touch lighter than the window, or see-through dark over the wallpaper.
    readonly property color cardColor: mode === "page" ? Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.62) : Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.045)
    readonly property color rowHoverColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.07)
    readonly property color borderColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.1)
    readonly property color primaryTextColor: qreep.on_surface
    readonly property color secondaryTextColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.66)
    readonly property color faintTextColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.4)
    readonly property color errorTextColor: qreep.error
    readonly property color successTextColor: qreep.successColor
}
