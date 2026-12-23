import QtQuick

// A month to choose a day from. It gets its keys from whoever has the focus.
Item {
    id: rootPlatenDayPicker

    required property QtObject pt
    property date day: new Date()
    readonly property date today: new Date()
    readonly property int cell: Math.floor(width / 7)
    readonly property var words: Qt.locale("en_GB")
    readonly property string iso: Qt.formatDate(day, "yyyy-MM-dd")
    // Monday first.
    readonly property int offset: (new Date(day.getFullYear(), day.getMonth(), 1).getDay() + 6) % 7

    signal picked

    implicitHeight: 66 + 6 * 34

    function open(text) {
        const parts = String(text).split("-").map(Number);

        choose(parts.length === 3 && parts[0] > 0 ? new Date(parts[0], parts[1] - 1, parts[2]) : new Date());
    }

    // Nobody finished a book tomorrow.
    function choose(date) {
        const now = new Date();

        day = date > now ? now : date;
    }

    function moveDays(count) {
        choose(new Date(day.getFullYear(), day.getMonth(), day.getDate() + count));
    }

    // 31 March and one month back is the last of February, not the 3rd of March.
    function moveMonths(count) {
        const last = new Date(day.getFullYear(), day.getMonth() + count + 1, 0).getDate();

        choose(new Date(day.getFullYear(), day.getMonth() + count, Math.min(day.getDate(), last)));
    }

    function handleKey(event): bool {
        switch (event.key) {
        case Qt.Key_Left:
            moveDays(-1);
            return true;
        case Qt.Key_Right:
            moveDays(1);
            return true;
        case Qt.Key_Up:
            moveDays(-7);
            return true;
        case Qt.Key_Down:
            moveDays(7);
            return true;
        case Qt.Key_PageUp:
            moveMonths(-1);
            return true;
        case Qt.Key_PageDown:
            moveMonths(1);
            return true;
        case Qt.Key_Home:
            choose(new Date());
            return true;
        }
        return false;
    }

    component Caps: Text {
        color: rootPlatenDayPicker.pt.helpKeyColor
        textFormat: Text.PlainText
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        font.family: rootPlatenDayPicker.pt.calendarCapsFamily
        font.pixelSize: 20
    }

    Caps {
        width: rootPlatenDayPicker.cell * 7
        font.pixelSize: 24
        font.letterSpacing: 2
        text: rootPlatenDayPicker.words.toString(rootPlatenDayPicker.day, "MMMM yyyy").toUpperCase()
    }
    Repeater {
        model: 7

        Caps {
            required property int index

            x: index * rootPlatenDayPicker.cell
            y: 36
            width: rootPlatenDayPicker.cell
            font.pixelSize: 15
            opacity: 0.55
            text: rootPlatenDayPicker.words.dayName((index + 1) % 7, Locale.ShortFormat).toUpperCase()
        }
    }
    Repeater {
        model: new Date(rootPlatenDayPicker.day.getFullYear(), rootPlatenDayPicker.day.getMonth() + 1, 0).getDate()

        Item {
            id: box

            required property int index
            readonly property int place: index + rootPlatenDayPicker.offset
            readonly property date date: new Date(rootPlatenDayPicker.day.getFullYear(), rootPlatenDayPicker.day.getMonth(), index + 1)
            readonly property bool isChosen: rootPlatenDayPicker.day.getDate() === index + 1
            readonly property bool isToday: date.toDateString() === rootPlatenDayPicker.today.toDateString()
            readonly property bool isLater: date > rootPlatenDayPicker.today

            x: place % 7 * rootPlatenDayPicker.cell
            y: 62 + Math.floor(place / 7) * 34
            width: rootPlatenDayPicker.cell
            height: 34

            Rectangle {
                anchors.centerIn: parent
                width: 32
                height: 32
                radius: 16
                color: box.isChosen ? rootPlatenDayPicker.pt.printSpotColor : "transparent"
                border.width: box.isToday && !box.isChosen ? 2 : 0
                border.color: rootPlatenDayPicker.pt.printSpotColor
            }
            Caps {
                anchors.fill: parent
                opacity: box.isLater ? 0.25 : 1
                color: box.isChosen ? rootPlatenDayPicker.pt.onSpotColor : rootPlatenDayPicker.pt.helpKeyColor
                text: box.index + 1
            }
            MouseArea {
                anchors.fill: parent
                enabled: !box.isLater
                onClicked: {
                    if (box.isChosen)
                        rootPlatenDayPicker.picked();
                    else
                        rootPlatenDayPicker.choose(box.date);
                }
            }
        }
    }
}
