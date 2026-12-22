import QtQuick

QtObject {
    id: rootUpcheckerTheme

    required property QtObject qreep

    readonly property int buttonIconPixelSize: 24
    readonly property int buttonTextPixelSize: 14
    readonly property int buttonContentSpacing: 8

    // Commands. The update command path lives in UpcheckerService, and only there.
    readonly property var updateTerminalCommand: qreep.terminalCommand([])
    readonly property string updateCommand: "update-btw"
    readonly property string restartCheckCommand: "restart-check"
    readonly property string restartCheckTimezone: "Europe/Luxembourg"
    readonly property string restartSessionPackages: "xorg-server,xorg-xwayland,hyprland,waybar,xdg-desktop-portal-hyprland"
    readonly property string restartRebootPackages: "systemd,linux-firmware,intel-ucode"

    // Tooltip: how many wait, the biggest changes first, what comes afterwards.
    readonly property int tooltipNumberPixelSize: 30
    readonly property int tooltipBodyPixelSize: 13
    readonly property int tooltipSmallPixelSize: 12
    readonly property int tooltipNameWidth: 170
    readonly property int tooltipWidth: 360
    readonly property int tooltipMaxRows: 8

    // Panel: a card hanging from the bar. The chosen row opens to show its details.
    readonly property int enterDuration: 620
    readonly property int exitDuration: 700
    readonly property real glideSpring: 4.2
    readonly property real glideDamping: 0.32
    readonly property int panelWidth: 600
    readonly property int panelMargin: 15
    readonly property int panelRadius: 26
    readonly property int panelPadding: 22
    readonly property int panelTravel: 40
    readonly property int maxListHeight: 620
    readonly property int rowHeight: 46
    readonly property int rowRadius: 16
    readonly property int rowPadding: 14
    readonly property int numberPixelSize: 44
    readonly property int namePixelSize: 15
    readonly property int bodyPixelSize: 13
    readonly property int smallPixelSize: 12
    readonly property int dependencyPreviewLimit: 8

    readonly property color panelColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.8)
    readonly property color borderColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.1)
    readonly property color glideColor: Qt.rgba(qreep.primary.r, qreep.primary.g, qreep.primary.b, 0.12)
    readonly property color fieldColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.06)
    readonly property color accentColor: qreep.primary
    readonly property color onAccentColor: qreep.on_primary
    readonly property color goodColor: qreep.successColor
    readonly property color warningColor: qreep.warningColor
    readonly property color errorColor: qreep.error
    readonly property color textColor: qreep.on_surface
    readonly property color dimColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.62)
    readonly property color faintColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.35)

    // The pill's nudge when a refresh lands.
    readonly property real pulseScale: 1.22
    readonly property real pulseSettleScale: 0.96
    readonly property real pulseRotation: 6
    readonly property real pulseRotationSettle: 2
    readonly property int pulseOutDuration: 160
    readonly property int pulseSettleDuration: 140
    readonly property int pulseInDuration: 180
}
