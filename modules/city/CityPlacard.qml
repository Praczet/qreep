import QtQuick

// One text of the city as a small sign: a heading, the words as the sign breaks them, the
// small print, and the button or the sponsor where it has one.
Rectangle {
    id: rootCityPlacard

    required property color tone
    required property color accent
    // { head, lines, small, button, sponsor }, "" for what it does not have.
    required property var sign
    // More than one: it turns them, as the billboard does. All are as tall as the tallest.
    property var pages: []
    property int page: 0
    readonly property var shown: pages.length > 1 ? pages[page % pages.length] : sign
    readonly property int rows: pages.reduce((most, one) => Math.max(most, one.lines.length), sign.lines.length)

    onPagesChanged: page = 0

    Timer {
        interval: 3600
        repeat: true
        running: rootCityPlacard.pages.length > 1 && rootCityPlacard.visible
        onTriggered: rootCityPlacard.page++
    }

    implicitHeight: body.implicitHeight + 40
    radius: 8
    color: Qt.rgba(0, 0, 0, 0.28)
    border.width: 2
    border.color: Qt.alpha(tone, 0.6)

    component Print: Text {
        width: body.width
        visible: text.length > 0
        horizontalAlignment: Text.AlignHCenter
        color: rootCityPlacard.tone
        textFormat: Text.PlainText
        font.family: "Nimbus Sans Narrow"
        font.weight: Font.Bold
    }

    Column {
        id: body

        anchors.centerIn: parent
        width: parent.width - 36
        spacing: 8

        Print {
            text: rootCityPlacard.shown.head || ""
            color: rootCityPlacard.accent
            font.pixelSize: 14
            font.letterSpacing: 2
        }

        Column {
            width: parent.width

            Repeater {
                model: rootCityPlacard.shown.lines.concat(Array(Math.max(0, rootCityPlacard.rows - rootCityPlacard.shown.lines.length)).fill(" "))

                Print {
                    required property string modelData

                    text: modelData
                    font.pixelSize: 32
                    minimumPixelSize: 14
                    fontSizeMode: Text.HorizontalFit
                }
            }
        }

        Print {
            text: rootCityPlacard.shown.small || ""
            font.pixelSize: 14
            font.weight: Font.Normal
            wrapMode: Text.Wrap
            opacity: 0.85
        }

        Print {
            text: rootCityPlacard.shown.sponsor || ""
            font.pixelSize: 12
            font.weight: Font.Normal
            wrapMode: Text.Wrap
            opacity: 0.6
        }

        Print {
            text: rootCityPlacard.pages.length > 1 ? (rootCityPlacard.page % rootCityPlacard.pages.length + 1) + " / " + rootCityPlacard.pages.length : ""
            font.pixelSize: 12
            opacity: 0.5
        }

        Rectangle {
            visible: button.text.length > 0
            width: parent.width
            height: 26
            color: "transparent"
            border.width: 1
            border.color: Qt.alpha(rootCityPlacard.tone, 0.7)

            Print {
                id: button

                anchors.centerIn: parent
                text: rootCityPlacard.shown.button || ""
                font.pixelSize: 13
            }
        }
    }
}
