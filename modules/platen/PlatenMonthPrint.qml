import QtQuick

// One ink of the wall calendar header: the whole month, today on a dot, the days before it
// crossed out. Two passes like PlatenCalendarPrint; only alpha matters here too.
Item {
    id: rootPlatenMonthPrint

    required property QtObject pt
    required property date day
    required property bool spot
    required property real side

    readonly property var words: Qt.locale(pt.calendarLocale)
    readonly property int daysInMonth: new Date(day.getFullYear(), day.getMonth() + 1, 0).getDate()
    // Empty cells before the 1st. The week starts on Monday.
    readonly property int lead: (new Date(day.getFullYear(), day.getMonth(), 1).getDay() + 6) % 7
    readonly property int weeks: Math.ceil((lead + daysInMonth) / 7)
    readonly property real cellWidth: (width - 2 * side) / 7
    readonly property real gridTop: 206
    readonly property real cellHeight: (height - 26 - gridTop) / weeks

    component Caps: Text {
        color: "black"
        textFormat: Text.PlainText
        font.family: rootPlatenMonthPrint.pt.calendarCapsFamily
    }

    Caps {
        id: month

        x: rootPlatenMonthPrint.side
        y: 14
        visible: !rootPlatenMonthPrint.spot
        font.pixelSize: 128
        font.letterSpacing: 4
        text: rootPlatenMonthPrint.words.standaloneMonthName(rootPlatenMonthPrint.day.getMonth(), Locale.LongFormat).toUpperCase()
    }
    Text {
        anchors.baseline: month.baseline
        x: parent.width - rootPlatenMonthPrint.side - width
        visible: rootPlatenMonthPrint.spot
        color: "black"
        font.family: rootPlatenMonthPrint.pt.calendarNumberFamily
        font.pixelSize: 72
        text: rootPlatenMonthPrint.day.getFullYear()
    }
    Rectangle {
        x: rootPlatenMonthPrint.side
        y: 150
        width: parent.width - 2 * x
        height: 6
        visible: !rootPlatenMonthPrint.spot
        color: "black"
    }
    Rectangle {
        x: rootPlatenMonthPrint.side
        y: parent.height - 14
        width: parent.width - 2 * x
        height: 2
        visible: !rootPlatenMonthPrint.spot
        color: "black"
    }

    Repeater {
        model: 7

        Caps {
            required property int index

            x: rootPlatenMonthPrint.side + (index + 0.5) * rootPlatenMonthPrint.cellWidth - width / 2
            y: 168
            visible: rootPlatenMonthPrint.spot === (index === 6)
            font.pixelSize: 26
            font.letterSpacing: 2
            text: rootPlatenMonthPrint.words.standaloneDayName((index + 1) % 7, Locale.ShortFormat).replace(".", "").toUpperCase()
        }
    }

    Repeater {
        model: rootPlatenMonthPrint.daysInMonth

        Item {
            id: cell

            required property int index
            readonly property int slot: rootPlatenMonthPrint.lead + index
            readonly property bool sunday: slot % 7 === 6
            readonly property bool today: index + 1 === rootPlatenMonthPrint.day.getDate()
            readonly property bool past: index + 1 < rootPlatenMonthPrint.day.getDate()

            x: rootPlatenMonthPrint.side + (slot % 7) * rootPlatenMonthPrint.cellWidth
            y: rootPlatenMonthPrint.gridTop + Math.floor(slot / 7) * rootPlatenMonthPrint.cellHeight
            width: rootPlatenMonthPrint.cellWidth
            height: rootPlatenMonthPrint.cellHeight

            Rectangle {
                anchors.centerIn: parent
                width: Math.min(parent.height + 8, 60)
                height: width
                radius: width / 2
                visible: rootPlatenMonthPrint.spot && cell.today
                color: "black"
            }
            Caps {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 2
                // Today is black even on a Sunday: it already stands on red.
                visible: rootPlatenMonthPrint.spot === (cell.sunday && !cell.today)
                font.pixelSize: 40
                text: cell.index + 1
            }
            // Crossed out by hand, so no two strokes lie the same.
            Rectangle {
                anchors.centerIn: parent
                width: 54
                height: 3.5
                radius: 2
                rotation: -32 + (cell.index * 37 % 11 - 5) * 1.6
                visible: rootPlatenMonthPrint.spot && cell.past
                color: "black"
            }
        }
    }
}
