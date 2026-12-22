import QtQuick

QtObject {
    id: rootClockTheme

    required property QtObject qreep

    readonly property int timePixelSize: 42
    readonly property int datePixelSize: 14
    readonly property int secondRefreshInterval: 1000
    readonly property int minuteRefreshInterval: 60000
    readonly property int minimumRefreshInterval: 50
    readonly property int eventIndicatorSize: 8
    readonly property int eventIndicatorRadius: 4
    readonly property int personalEventIndicatorSize: 10
    readonly property int personalEventIndicatorRadius: 5
    readonly property int eventIndicatorSpacing: 4
    readonly property int maxEventIndicators: qreep.config.int("bar.clock.maxEventDots", 5, 0, 12)
    readonly property int changePulseLoops: 3
    readonly property int changePulseDuration: 140
    readonly property real changePulseScale: 1.5
    readonly property var changePulseColors: [qreep.primary, qreep.warningColor, qreep.error, qreep.warningColor]

    // Hover card: the date, today as a line of hours, now and next, the rest of today.
    readonly property int tooltipWidth: 380
    readonly property int tooltipDayStart: 8
    readonly property int tooltipDayEnd: 18
    readonly property int tooltipShown: 6
    readonly property int tooltipWhenWidth: 112
    readonly property int tooltipNumberPixelSize: 24
    readonly property int tooltipBodyPixelSize: 13
    readonly property int tooltipSmallPixelSize: 11
    readonly property color tooltipTextColor: qreep.on_surface
    readonly property color tooltipDimColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.66)
    readonly property color tooltipFaintColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.4)
    readonly property color tooltipTrackColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.08)
    readonly property color tooltipAccentColor: qreep.primary
    readonly property color tooltipEventColor: qreep.tertiary
    readonly property color tooltipPersonalColor: qreep.primary
}
