import QtQuick

// A level as a bar: the track runs to `most` (the service lets volume past 100%),
// a thin mark stands at 100%, and the part past it is drawn in the warning colour.
Rectangle {
    id: rootVolumeTooltipBar

    required property QtObject vt
    property real level: 0
    property real most: 1
    property bool muted: false

    readonly property real full: width / Math.max(1, most)

    radius: height / 2
    color: vt.tooltipTrackColor

    // Up to 100%.
    Rectangle {
        width: Math.min(rootVolumeTooltipBar.level, 1) * rootVolumeTooltipBar.full
        height: parent.height
        radius: parent.radius
        color: rootVolumeTooltipBar.muted ? rootVolumeTooltipBar.vt.tooltipDimColor : rootVolumeTooltipBar.vt.tooltipAccentColor
        opacity: rootVolumeTooltipBar.muted ? 0.35 : 1
    }

    // Past 100%: louder than the device meant, so it says so.
    Rectangle {
        visible: rootVolumeTooltipBar.level > 1
        x: rootVolumeTooltipBar.full
        width: (rootVolumeTooltipBar.level - 1) * rootVolumeTooltipBar.full
        height: parent.height
        radius: parent.radius
        color: rootVolumeTooltipBar.vt.tooltipMutedColor
        opacity: rootVolumeTooltipBar.muted ? 0.35 : 1
    }

    Rectangle {
        visible: rootVolumeTooltipBar.most > 1
        x: rootVolumeTooltipBar.full - 1
        y: -2
        width: 2
        height: parent.height + 4
        radius: 1
        color: rootVolumeTooltipBar.vt.tooltipFaintColor
    }
}
