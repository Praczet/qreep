import QtQuick
import "../bymysoul"
import "QookbookMeals.js" as Meals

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
    readonly property color guideColor: Qt.alpha(accentColor, 0.13)
    // What PlacesKeyCap asks for.
    readonly property QtObject keyCap: QtObject {
        readonly property color keyCapColor: rootQookbookTheme.qreep.surfaceContainerHighest
        readonly property color primaryTextColor: rootQookbookTheme.textColor
        readonly property string monoFontFamily: rootQookbookTheme.iconFontFamily
        readonly property int metaPixelSize: 13

        function withAlpha(color, alpha) {
            return Qt.alpha(color, alpha);
        }
    }
    readonly property string iconFontFamily: qreep.iconFontFamily

    // The planner's week, not the calendars: the day it starts on (0 is Sunday), and any day of a week in
    // which you cook. Every second week from there is yours; empty means all of them are.
    readonly property int weekStart: Meals.WEEKDAYS.indexOf(qreep.config.choice("qookbook.weekStart", "monday", Meals.WEEKDAYS))
    readonly property string myWeek: String(qreep.config.get("qookbook.myWeek", ""))

    readonly property int pageWidth: 1812
    readonly property int pageHeight: 1200
    readonly property int pageMargin: 40
    readonly property int weekHeight: 290

    // What a dish without a photo stands on. The same name has the same one everywhere.
    function cloth(title) {
        return Qt.hsva(Array.from(title).reduce((sum, letter) => (sum * 31 + letter.charCodeAt(0)) % 997, 7) / 997, 0.45, 0.36, 1);
    }
}
