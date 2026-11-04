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
}
