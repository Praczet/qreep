import QtQuick

QtObject {
    id: rootMonitorProfileTheme

    readonly property int buttonIconPixelSize: 24
    readonly property int buttonTextPixelSize: 14
    readonly property int buttonContentSpacing: 8

    readonly property real pulseScale: 1.2
    readonly property real pulseRotation: 15
    readonly property real pulseSettleScale: 1.1
    readonly property real pulseRotationSettle: 5
    readonly property int pulseOutDuration: 200
    readonly property int pulseSettleDuration: 150
    readonly property int pulseInDuration: 200

    // Right-click popup: the profiles for the screens connected now.
    readonly property int popupWidth: 250
    readonly property int popupPadding: 12
    readonly property int popupRadius: 14
    readonly property int popupTopOffset: 10
    readonly property int popupRowSpacing: 4
    readonly property int popupRowHeight: 34
    readonly property int popupRowRadius: 8
    readonly property int popupRowPadding: 10
    readonly property int popupTitlePixelSize: 14
    readonly property int popupBodyPixelSize: 13
}
