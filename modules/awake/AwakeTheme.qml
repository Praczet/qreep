import QtQuick

QtObject {
    id: rootAwakeTheme

    required property QtObject qreep

    // Bar pill: one cup, and the time left when the hold has an end.
    readonly property string icon: "󰅶"
    readonly property int iconPixelSize: 24
    readonly property int textPixelSize: 14
    readonly property int contentSpacing: 6
    readonly property color iconColor: qreep.primary
    readonly property color textColor: qreep.on_surface
    readonly property int ackDuration: 260
}
