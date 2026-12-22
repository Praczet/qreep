import QtQuick

// One event on the calendar page's day card: a bar in its colour, when, and what,
// with where and which calendar under it. `note` says "now" or "in 40 min".
Item {
    id: rootCalendarDayEvent

    required property QtObject ct
    property string when
    property string until
    property string title
    property string meta
    property string note
    property bool uni: false
    property bool personal: false
    property bool faded: false
    property color tone: ct.pageEventColor

    readonly property bool lit: note.startsWith("now")

    height: Math.max(timeColumn.implicitHeight, words.implicitHeight)
    opacity: faded ? 0.42 : 1

    Rectangle {
        width: rootCalendarDayEvent.lit ? 6 : 4
        height: parent.height
        radius: 3
        color: rootCalendarDayEvent.tone
    }

    Column {
        id: timeColumn

        x: 20
        width: 70

        Text {
            text: rootCalendarDayEvent.when
            color: rootCalendarDayEvent.lit ? rootCalendarDayEvent.ct.pageAccentColor : rootCalendarDayEvent.ct.pageTextColor
            font.pixelSize: rootCalendarDayEvent.ct.pageBodyPixelSize + 2
            font.features: { "tnum": 1 }
        }

        Text {
            visible: text.length > 0
            text: rootCalendarDayEvent.until
            color: rootCalendarDayEvent.ct.pageFaintColor
            font.pixelSize: rootCalendarDayEvent.ct.pageBodyPixelSize - 1
            font.features: { "tnum": 1 }
        }
    }

    Column {
        id: words

        x: 104
        width: parent.width - x
        spacing: 3

        Text {
            width: parent.width
            text: rootCalendarDayEvent.title
            textFormat: Text.PlainText
            color: rootCalendarDayEvent.ct.pageTextColor
            font.pixelSize: rootCalendarDayEvent.ct.pageBodyPixelSize + 2
            font.weight: rootCalendarDayEvent.lit || rootCalendarDayEvent.personal ? Font.DemiBold : Font.Normal
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
        }

        Row {
            visible: rootCalendarDayEvent.meta.length > 0 || rootCalendarDayEvent.uni || rootCalendarDayEvent.note.length > 0
            width: parent.width
            spacing: 8

            Rectangle {
                visible: rootCalendarDayEvent.uni
                anchors.verticalCenter: parent.verticalCenter
                width: uniText.implicitWidth + 12
                height: 18
                radius: 6
                color: rootCalendarDayEvent.ct.pageHoverColor

                Text {
                    id: uniText

                    anchors.centerIn: parent
                    text: "uni"
                    color: rootCalendarDayEvent.ct.pageDimColor
                    font.pixelSize: rootCalendarDayEvent.ct.pageSmallPixelSize
                    font.weight: Font.DemiBold
                }
            }

            Text {
                visible: text.length > 0
                anchors.verticalCenter: parent.verticalCenter
                text: rootCalendarDayEvent.note
                color: rootCalendarDayEvent.ct.pageAccentColor
                font.pixelSize: rootCalendarDayEvent.ct.pageBodyPixelSize - 1
            }

            Text {
                visible: text.length > 0
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, parent.width - x)
                text: rootCalendarDayEvent.meta
                textFormat: Text.PlainText
                color: rootCalendarDayEvent.ct.pageDimColor
                font.pixelSize: rootCalendarDayEvent.ct.pageBodyPixelSize - 1
                elide: Text.ElideRight
            }
        }
    }
}
