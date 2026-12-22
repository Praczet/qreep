import QtQuick

// The month card of the calendar page: the month's name with arrows, and its days.
// Today has a ring, the chosen day is filled, and each day with events carries a dot
// per event (up to three). Days already gone are dimmer. Scroll turns the month.
// No Quickshell imports, so it can be drawn offscreen.
Rectangle {
    id: rootCalendarMonth

    required property QtObject ct
    required property QtObject events
    required property date selectedDate
    required property date today

    readonly property int revision: events.revision
    readonly property int firstWeekday: Qt.locale().firstDayOfWeek % 7
    readonly property date monthStart: new Date(selectedDate.getFullYear(), selectedDate.getMonth(), 1)
    // Blank cells before the 1st, then the days.
    readonly property int lead: (monthStart.getDay() - firstWeekday + 7) % 7
    readonly property int dayCount: new Date(selectedDate.getFullYear(), selectedDate.getMonth() + 1, 0).getDate()

    signal dayChosen(date day)
    signal monthMoved(int step)

    radius: ct.pageRadius
    color: ct.pageCardColor
    border.width: 1
    border.color: ct.pageBorderColor

    function sameDay(a, b) {
        return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
    }

    Column {
        x: rootCalendarMonth.ct.pagePadding
        y: rootCalendarMonth.ct.pagePadding
        width: parent.width - rootCalendarMonth.ct.pagePadding * 2
        spacing: 22

        Item {
            width: parent.width
            height: monthName.implicitHeight

            Text {
                id: monthName

                text: Qt.formatDate(rootCalendarMonth.monthStart, "MMMM")
                color: rootCalendarMonth.ct.pageTextColor
                font.pixelSize: rootCalendarMonth.ct.pageTitlePixelSize
                font.weight: Font.Light
            }

            Text {
                anchors.left: monthName.right
                anchors.leftMargin: 10
                anchors.baseline: monthName.baseline
                text: rootCalendarMonth.monthStart.getFullYear()
                color: rootCalendarMonth.ct.pageDimColor
                font.pixelSize: rootCalendarMonth.ct.pageBodyPixelSize
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: monthName.verticalCenter
                spacing: 4

                Repeater {
                    model: [-1, 1]

                    Rectangle {
                        required property int modelData

                        width: 36
                        height: 36
                        radius: 18
                        color: arrowHover.hovered ? rootCalendarMonth.ct.pageHoverColor : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: parent.modelData < 0 ? "‹" : "›"
                            color: rootCalendarMonth.ct.pageDimColor
                            font.pixelSize: 24
                        }

                        HoverHandler {
                            id: arrowHover

                            cursorShape: Qt.PointingHandCursor
                        }

                        TapHandler {
                            onTapped: rootCalendarMonth.monthMoved(parent.modelData)
                        }
                    }
                }
            }
        }

        Grid {
            id: days

            columns: 7
            readonly property real cell: width / 7

            width: parent.width

            Repeater {
                model: 7

                Text {
                    required property int index

                    width: days.cell
                    height: 30
                    horizontalAlignment: Text.AlignHCenter
                    text: Qt.locale().dayName((rootCalendarMonth.firstWeekday + index) % 7, Locale.ShortFormat).slice(0, 2)
                    color: rootCalendarMonth.ct.pageFaintColor
                    font.pixelSize: rootCalendarMonth.ct.pageSmallPixelSize
                    font.weight: Font.DemiBold
                }
            }

            Repeater {
                model: rootCalendarMonth.lead + rootCalendarMonth.dayCount

                Item {
                    id: cellItem

                    required property int index

                    readonly property int dayNumber: index - rootCalendarMonth.lead + 1
                    readonly property bool real: dayNumber >= 1
                    readonly property date day: new Date(rootCalendarMonth.monthStart.getFullYear(), rootCalendarMonth.monthStart.getMonth(), Math.max(1, dayNumber))
                    readonly property bool isToday: real && rootCalendarMonth.sameDay(day, rootCalendarMonth.today)
                    readonly property bool chosen: real && rootCalendarMonth.sameDay(day, rootCalendarMonth.selectedDate)
                    readonly property bool gone: real && day < new Date(rootCalendarMonth.today.getFullYear(), rootCalendarMonth.today.getMonth(), rootCalendarMonth.today.getDate())
                    readonly property var dayEvents: {
                        rootCalendarMonth.revision;
                        return real ? rootCalendarMonth.events.eventsForDate(day) : [];
                    }

                    width: days.cell
                    height: rootCalendarMonth.ct.pageDayHeight

                    Rectangle {
                        anchors.centerIn: parent
                        width: Math.min(parent.width, parent.height) - 6
                        height: width
                        radius: width / 2
                        visible: cellItem.real
                        color: cellItem.chosen ? rootCalendarMonth.ct.pageAccentColor : dayHover.hovered ? rootCalendarMonth.ct.pageHoverColor : "transparent"
                        border.width: cellItem.isToday && !cellItem.chosen ? 2 : 0
                        border.color: rootCalendarMonth.ct.pageAccentColor
                    }

                    Text {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -3
                        visible: cellItem.real
                        text: cellItem.dayNumber
                        color: cellItem.chosen ? rootCalendarMonth.ct.pageOnAccentColor : cellItem.gone ? rootCalendarMonth.ct.pageFaintColor : rootCalendarMonth.ct.pageTextColor
                        font.pixelSize: rootCalendarMonth.ct.pageDayPixelSize
                        font.weight: cellItem.isToday || cellItem.chosen ? Font.DemiBold : Font.Normal
                    }

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: 13
                        spacing: 3

                        Repeater {
                            model: cellItem.dayEvents.slice(0, 3)

                            Rectangle {
                                required property var modelData

                                width: 5
                                height: 5
                                radius: 2.5
                                color: cellItem.chosen ? rootCalendarMonth.ct.pageOnAccentColor : rootCalendarMonth.events.eventColor(modelData, rootCalendarMonth.events.isPersonalEvent(modelData) ? rootCalendarMonth.ct.pagePersonalColor : rootCalendarMonth.ct.pageEventColor)
                                opacity: cellItem.gone ? 0.45 : 1
                            }
                        }
                    }

                    HoverHandler {
                        id: dayHover

                        enabled: cellItem.real
                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        enabled: cellItem.real
                        onTapped: rootCalendarMonth.dayChosen(cellItem.day)
                    }
                }
            }
        }
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => rootCalendarMonth.monthMoved(event.angleDelta.y > 0 ? -1 : 1)
    }
}
