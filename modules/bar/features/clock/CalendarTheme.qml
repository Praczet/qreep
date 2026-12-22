import QtQuick

QtObject {
    id: rootCalendarTheme

    required property QtObject qreep

    readonly property color backgroundColor: qreep.surface
    readonly property color headerTextColor: qreep.on_surface
    readonly property color dayTextColor: qreep.on_surface
    readonly property color mutedTextColor: qreep.on_surface_variant
    readonly property color todayTextColor: qreep.on_primary_container
    readonly property color selectedDayBackgroundColor: qreep.surfaceContainerHigh

    // Defaults; settings.json overrides them, usually through QyUI.
    readonly property bool showUpcomingPersonalEvents: qreep.config.bool("bar.calendar.showUpcomingPersonal", true)
    readonly property int upcomingPersonalEventLimit: qreep.config.int("bar.calendar.upcomingPersonalLimit", 10, 1, 30)

    readonly property int popupOffsetY: 6
    readonly property int pullConfirmWidth: 320
    readonly property int pullConfirmPadding: 16
    readonly property int pullConfirmSpacing: 12
    readonly property int pullConfirmTitlePixelSize: 15
    readonly property int pullConfirmContentPixelSize: 12
    readonly property int pullConfirmButtonHeight: 30
    readonly property int pullConfirmButtonRadius: 8
    readonly property int pullConfirmButtonSpacing: 10
    readonly property int pullConfirmButtonPixelSize: 12
    readonly property bool useDefaultReminders: qreep.config.bool("bar.calendar.defaultReminders", true)
    readonly property int defaultReminderMinutes: qreep.config.int("bar.calendar.defaultReminderMinutes", 10, 0, 240)
    readonly property int reminderCheckInterval: 60000
    readonly property int eventCacheRefreshInterval: 60000

    // The calendar page: the chosen day as a heading, the month and the day as cards.
    readonly property int pageEnterDuration: 760
    readonly property int pageExitDuration: 900
    readonly property int pageMonthWidth: 520
    readonly property int pageDayWidth: 680
    readonly property int pageWeatherWidth: 480
    readonly property int pageCardHeight: 600
    readonly property int pageGap: 28
    readonly property int pagePadding: 40
    readonly property int pageRadius: 28
    readonly property int pageDayHeight: 66
    readonly property int pageDayStart: 8
    readonly property int pageDayEnd: 18
    readonly property int pageHeadingPixelSize: 56
    readonly property int pageTitlePixelSize: 30
    readonly property int pageDayPixelSize: 18
    readonly property int pageBodyPixelSize: 15
    readonly property int pageSmallPixelSize: 12
    readonly property color pageScrimColor: Qt.rgba(qreep.background.r, qreep.background.g, qreep.background.b, 0.62)
    readonly property color pageCardColor: Qt.rgba(qreep.surface.r, qreep.surface.g, qreep.surface.b, 0.84)
    readonly property color pageBorderColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.1)
    readonly property color pageHoverColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.08)
    readonly property color pageTrackColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.08)
    readonly property color pageTextColor: qreep.on_surface
    readonly property color pageDimColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.66)
    readonly property color pageFaintColor: Qt.rgba(qreep.on_surface.r, qreep.on_surface.g, qreep.on_surface.b, 0.4)
    readonly property color pageAccentColor: qreep.primary
    readonly property color pageOnAccentColor: qreep.on_primary
    readonly property color pageEventColor: qreep.tertiary
    readonly property color pagePersonalColor: qreep.primary
    readonly property color pageWarningColor: qreep.warningColor
}
