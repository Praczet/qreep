import QtQuick

// What one of the city's signs says: whose it is, the words, the small print. New words fade in after the
// old ones are gone.
Item {
    id: rootCitySign

    required property QtObject ct
    property string who
    property string words
    property string small

    // They change together, so they are taken over together, once.
    onWhoChanged: Qt.callLater(turn)
    onWordsChanged: Qt.callLater(turn)
    onSmallChanged: Qt.callLater(turn)
    Component.onCompleted: take()

    implicitHeight: said.implicitHeight

    Item {
        id: said

        width: parent.width
        implicitHeight: spoken.implicitHeight

        Text {
            id: whoText

            anchors.baseline: spoken.top
            anchors.baselineOffset: wordsText.baselineOffset
            width: 150
            textFormat: Text.PlainText
            color: rootCitySign.ct.dimColor
            font.family: rootCitySign.ct.fontFamily
            font.pixelSize: rootCitySign.ct.bodyPixelSize - 1
            elide: Text.ElideRight
        }

        Column {
            id: spoken

            x: 164
            width: parent.width - x
            spacing: 2

            Text {
                id: wordsText

                width: parent.width
                textFormat: Text.PlainText
                color: rootCitySign.ct.textColor
                font.family: rootCitySign.ct.fontFamily
                font.pixelSize: rootCitySign.ct.bodyPixelSize
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }

            Text {
                id: smallText

                visible: text.length > 0
                width: parent.width
                textFormat: Text.PlainText
                color: rootCitySign.ct.dimColor
                font.family: rootCitySign.ct.fontFamily
                font.pixelSize: rootCitySign.ct.bodyPixelSize - 2
                elide: Text.ElideRight
            }
        }
    }

    SequentialAnimation {
        id: change

        NumberAnimation {
            target: said
            property: "opacity"
            to: 0
            duration: 350
        }

        ScriptAction {
            script: rootCitySign.take()
        }

        NumberAnimation {
            target: said
            property: "opacity"
            to: 1
            duration: 600
        }
    }

    function turn() {
        if (who !== whoText.text || words !== wordsText.text || small !== smallText.text)
            change.restart();
    }

    function take() {
        whoText.text = who;
        wordsText.text = words;
        smallText.text = small;
    }
}
