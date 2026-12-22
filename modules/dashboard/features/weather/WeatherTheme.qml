import QtQuick

// The weather card, wherever it is shown: the dashboard and the calendar page.
QtObject {
    id: rootWeatherTheme

    required property QtObject qreep

    readonly property int skyHeight: 150
    readonly property int hoursHeight: 64
    readonly property int rowHeight: 26
    readonly property int heroIconSize: 40
    readonly property int rowIconSize: 18
    readonly property int moonSize: 16
    readonly property int heroPixelSize: 54
    readonly property int titlePixelSize: 16
    readonly property int bodyPixelSize: 13
    readonly property int smallPixelSize: 11
    readonly property int sectionSpacing: 18

    readonly property color textColor: qreep.on_surface
    readonly property color dimColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.66)
    readonly property color faintColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.38)
    readonly property color lineColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.16)
    readonly property color trackColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.08)
    readonly property color nightColor: Qt.rgba(qreep.background.r, qreep.background.g, qreep.background.b, 0.45)
    readonly property color highlightColor: Qt.rgba(qreep.primary.r, qreep.primary.g, qreep.primary.b, 0.14)
    readonly property color accentColor: qreep.primary
    readonly property color errorColor: qreep.error
    // Temperatures run from cool to warm; rain is the cool one, a little stronger.
    readonly property color coolColor: Qt.tint(qreep.on_surface, Qt.rgba(0.45, 0.68, 0.86, 0.75))
    readonly property color warmColor: qreep.warningColor
    readonly property color rainColor: Qt.tint(qreep.on_surface, Qt.rgba(0.4, 0.64, 0.88, 0.85))
    readonly property color sunColor: qreep.warningColor
    readonly property color moonColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.9)
    readonly property color moonDarkColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.12)
}
