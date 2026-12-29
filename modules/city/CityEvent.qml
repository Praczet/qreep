import QtQuick

// One thing on the city's day card, drawn as the calendar draws its events: a bar in its
// colour, when, and what. Lit while it goes on.
Item {
    id: rootCityEvent

    required property QtObject ct
    property string when
    property string until
    property string title
    property string meta
    property string note
    property color tone: ct.eventColor
    property bool lit: false

    implicitHeight: Math.max(times.implicitHeight, what.implicitHeight)

    Rectangle {
        width: rootCityEvent.lit ? 6 : 4
        height: parent.height
        radius: 3
        color: rootCityEvent.tone
    }

    Column {
        id: times

        x: 20
        width: 70

        Text {
            text: rootCityEvent.when
            color: rootCityEvent.lit ? rootCityEvent.ct.accentColor : rootCityEvent.ct.textColor
            font.family: rootCityEvent.ct.fontFamily
            font.pixelSize: rootCityEvent.ct.bodyPixelSize + 2
            font.features: { "tnum": 1 }
        }

        Text {
            visible: text.length > 0
            text: rootCityEvent.until
            color: rootCityEvent.ct.faintColor
            font.family: rootCityEvent.ct.fontFamily
            font.pixelSize: rootCityEvent.ct.bodyPixelSize - 1
            font.features: { "tnum": 1 }
        }
    }

    Column {
        id: what

        x: 104
        width: parent.width - x
        spacing: 3

        Text {
            width: parent.width
            text: rootCityEvent.title
            textFormat: Text.PlainText
            color: rootCityEvent.ct.textColor
            font.family: rootCityEvent.ct.fontFamily
            font.pixelSize: rootCityEvent.ct.bodyPixelSize + 2
            font.weight: rootCityEvent.lit ? Font.DemiBold : Font.Normal
            elide: Text.ElideRight
        }

        Row {
            width: parent.width
            spacing: 8

            Text {
                id: noteText

                text: rootCityEvent.note
                color: rootCityEvent.lit ? rootCityEvent.ct.accentColor : rootCityEvent.ct.dimColor
                font.family: rootCityEvent.ct.fontFamily
                font.pixelSize: rootCityEvent.ct.bodyPixelSize - 1
            }

            Text {
                visible: text.length > 0
                width: parent.width - noteText.width - parent.spacing
                text: rootCityEvent.meta
                textFormat: Text.PlainText
                color: rootCityEvent.lit ? rootCityEvent.ct.dimColor : rootCityEvent.ct.faintColor
                font.family: rootCityEvent.ct.fontFamily
                font.pixelSize: rootCityEvent.ct.bodyPixelSize - 1
                elide: Text.ElideRight
            }
        }
    }
}
