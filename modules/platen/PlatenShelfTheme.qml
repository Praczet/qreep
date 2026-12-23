import QtQuick

// The shelf in its own window or page: the desktop's palette instead of Platen's brown and
// cream. It has every name PlatenShelf, PlatenDayPicker and PlatenFormat ask PlatenTheme for.
QtObject {
    id: rootPlatenShelfTheme

    required property QtObject pt
    readonly property QtObject qreep: pt.qreep

    readonly property string shelfOrder: pt.shelfOrder
    readonly property string shelfGroup: pt.shelfGroup
    readonly property bool shelfStacks: pt.shelfStacks
    readonly property string bookStatus: pt.bookStatus
    readonly property string fontFamily: pt.fontFamily
    readonly property string calendarCapsFamily: pt.calendarCapsFamily
    readonly property int fadeDuration: pt.fadeDuration

    readonly property color helpColor: "transparent"
    readonly property color helpLineColor: pt.alpha(qreep.on_surface, 0.1)
    readonly property color helpKeyColor: qreep.on_surface
    readonly property color helpTextColor: pt.alpha(qreep.on_surface, 0.66)
    readonly property color messageErrorColor: qreep.error
    readonly property color printSpotColor: qreep.primary
    readonly property color onSpotColor: qreep.on_primary
    readonly property color selectionColor: pt.alpha(qreep.primary, 0.3)
    readonly property color lampColor: qreep.warningColor

    // Arriving and leaving, like the other pages. Linear: QreepEntrance does the curves.
    readonly property int enterDuration: 760
    readonly property int exitDuration: 900
    readonly property int windowWidth: 1424
    readonly property int windowHeight: 900
    readonly property int pageWidth: 1812
    readonly property int pageHeight: 1200
    readonly property int pageMargin: 40
    readonly property color windowColor: qreep.surface
    readonly property color cardColor: pt.alpha(qreep.surface, 0.62)
    readonly property color scrimColor: pt.alpha(qreep.background, 0.62)
}
