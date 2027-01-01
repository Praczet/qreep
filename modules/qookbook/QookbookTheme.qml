import QtQuick
import "../bymysoul"

// The desktop's colours, and the two typefaces of the book shelf. What a diagram needs is in ByMySoulTheme.
ByMySoulTheme {
    id: rootQookbookTheme

    readonly property string capsFamily: qreep.modules.platen.calendarCapsFamily
    readonly property string machineFamily: qreep.modules.platen.fontFamily
    readonly property color cardColor: Qt.alpha(qreep.surface, 0.62)
    readonly property color lineColor: Qt.alpha(qreep.on_surface, 0.1)
    readonly property color fieldColor: Qt.alpha(qreep.on_surface, 0.05)
    readonly property color onAccentColor: qreep.on_primary
    // Up to half an hour.
    readonly property color quickColor: qreep.successColor
    readonly property color gildingColor: "#f0dfb8"

    readonly property int pageWidth: 1812
    readonly property int pageHeight: 1200
    readonly property int pageMargin: 40
}
