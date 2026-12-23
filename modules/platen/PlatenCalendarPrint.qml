import QtQuick

// One ink of the calendar header. The page is printed in two passes, like a real screen
// print: `spot` is the colour, otherwise the black. Only alpha matters here: solid is solid
// ink, anything between becomes halftone dots in PlatenPaper.frag, which also picks the colour.
Item {
    id: rootPlatenCalendarPrint

    required property QtObject pt
    required property date day
    required property bool spot
    required property real side

    readonly property var words: Qt.locale(pt.calendarLocale)
    // Sundays are red in every calendar that ever hung in a kitchen.
    readonly property bool sunday: day.getDay() === 0
    readonly property bool leading: spot === sunday
    readonly property int dayOfYear: Math.round((Date.UTC(day.getFullYear(), day.getMonth(), day.getDate()) - Date.UTC(day.getFullYear(), 0, 1)) / 86400000) + 1
    readonly property int daysLeft: Math.round((Date.UTC(day.getFullYear(), 11, 31) - Date.UTC(day.getFullYear(), day.getMonth(), day.getDate())) / 86400000)
    readonly property int week: {
        const thursday = new Date(Date.UTC(day.getFullYear(), day.getMonth(), day.getDate()));

        thursday.setUTCDate(thursday.getUTCDate() + 4 - (thursday.getUTCDay() || 7));
        return Math.ceil(((thursday - Date.UTC(thursday.getUTCFullYear(), 0, 1)) / 86400000 + 1) / 7);
    }
    readonly property var captions: ({
        en: { day: "DAY OF THE YEAR", left: "DAYS LEFT", week: "WEEK" },
        pl: { day: "DZIEŃ ROKU", left: "DO KOŃCA ROKU", week: "TYDZIEŃ" },
        fr: { day: "JOUR DE L'ANNÉE", left: "JOURS RESTANTS", week: "SEMAINE" }
    })[pt.calendarLanguage]

    component Caps: Text {
        color: "black"
        textFormat: Text.PlainText
        font.family: rootPlatenCalendarPrint.pt.calendarCapsFamily
        font.pixelSize: 44
        font.letterSpacing: 5
    }

    // The sun behind the number, fading into dots towards the bottom.
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 74
        width: 292
        height: width
        radius: width / 2
        visible: rootPlatenCalendarPrint.spot && !rootPlatenCalendarPrint.sunday
        gradient: Gradient {
            GradientStop { position: 0; color: "#ff000000" }
            GradientStop { position: 0.35; color: "#f2000000" }
            GradientStop { position: 1; color: "#30000000" }
        }
    }
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 74
        width: 292
        height: width
        radius: width / 2
        visible: !rootPlatenCalendarPrint.spot && rootPlatenCalendarPrint.sunday
        gradient: Gradient {
            GradientStop { position: 0; color: "#70000000" }
            GradientStop { position: 1; color: "#18000000" }
        }
    }

    // Month and year, over a thick and a thin rule.
    Item {
        anchors.fill: parent
        visible: !rootPlatenCalendarPrint.spot

        Caps {
            x: rootPlatenCalendarPrint.side
            y: 18
            text: rootPlatenCalendarPrint.words.standaloneMonthName(rootPlatenCalendarPrint.day.getMonth(), Locale.LongFormat).toUpperCase()
        }
        Caps {
            x: parent.width - rootPlatenCalendarPrint.side - width + font.letterSpacing
            y: 18
            text: rootPlatenCalendarPrint.day.getFullYear()
        }
        Rectangle {
            x: rootPlatenCalendarPrint.side
            y: 70
            width: parent.width - 2 * x
            height: 5
            color: "black"
        }
        Rectangle {
            x: rootPlatenCalendarPrint.side
            y: 79
            width: parent.width - 2 * x
            height: 1.5
            color: "black"
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 222 - height / 2
        visible: rootPlatenCalendarPrint.leading
        text: rootPlatenCalendarPrint.day.getDate()
        color: "black"
        font.family: rootPlatenCalendarPrint.pt.calendarNumberFamily
        font.pixelSize: 268
    }

    Column {
        x: rootPlatenCalendarPrint.side
        y: 176
        visible: !rootPlatenCalendarPrint.spot

        Caps {
            font.pixelSize: 64
            font.letterSpacing: 1
            text: rootPlatenCalendarPrint.dayOfYear
        }
        Caps {
            font.pixelSize: 25
            font.letterSpacing: 3
            text: rootPlatenCalendarPrint.captions.day
        }
    }
    Column {
        x: parent.width - rootPlatenCalendarPrint.side - width
        y: 176
        visible: !rootPlatenCalendarPrint.spot

        Caps {
            anchors.right: parent.right
            font.pixelSize: 64
            font.letterSpacing: 1
            text: rootPlatenCalendarPrint.daysLeft
        }
        Caps {
            anchors.right: parent.right
            font.pixelSize: 25
            font.letterSpacing: 3
            text: rootPlatenCalendarPrint.captions.left
        }
    }

    Caps {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 372
        visible: rootPlatenCalendarPrint.leading
        font.pixelSize: 62
        font.letterSpacing: 14
        text: rootPlatenCalendarPrint.words.standaloneDayName(rootPlatenCalendarPrint.day.getDay(), Locale.LongFormat).toUpperCase()
    }

    // A rule with the week number sitting in it.
    Item {
        y: 452
        width: parent.width
        height: 24
        visible: !rootPlatenCalendarPrint.spot

        Caps {
            id: weekLabel

            anchors.centerIn: parent
            font.pixelSize: 25
            font.letterSpacing: 3
            text: rootPlatenCalendarPrint.captions.week + " " + rootPlatenCalendarPrint.week
        }
        Rectangle {
            x: rootPlatenCalendarPrint.side
            y: 11
            width: weekLabel.x - 14 - x
            height: 2
            color: "black"
        }
        Rectangle {
            x: weekLabel.x + weekLabel.width + 12
            y: 11
            width: parent.width - rootPlatenCalendarPrint.side - x
            height: 2
            color: "black"
        }
    }
}
