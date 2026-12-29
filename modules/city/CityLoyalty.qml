import QtQuick

// The people of one building, by how loyal they are: one bar of all of them, and a row for
// each group. The best come first, and those are the fanatics.
Column {
    id: rootCityLoyalty

    required property QtObject ct
    // How many homes in each group, from the fanatics to the rebels.
    property var counts: [0, 0, 0, 0, 0]
    property var levels: []
    property var colors: []
    readonly property int homes: counts.reduce((sum, count) => sum + count, 0)
    // 0 to 1: the bar is being drawn.
    property real grown: 1

    spacing: 8

    // The old screen has shades only; there the rebels are the hole in the bar.
    function tone(level) {
        if (!ct.crt)
            return colors[level];
        return level === 4 ? "transparent" : Qt.alpha(ct.accentColor, [1, 0.68, 0.42, 0.2][level]);
    }

    Row {
        id: bar

        width: parent.width
        height: 26
        spacing: 3

        Repeater {
            model: 5

            Rectangle {
                required property int index

                visible: rootCityLoyalty.counts[index] > 0
                width: rootCityLoyalty.homes > 0 ? (bar.width - 4 * bar.spacing) * rootCityLoyalty.counts[index] / rootCityLoyalty.homes * rootCityLoyalty.grown : 0
                height: bar.height
                radius: Math.min(5, width / 2)
                color: rootCityLoyalty.tone(index)
                border.width: index === 4 && rootCityLoyalty.ct.crt ? 1 : 0
                border.color: rootCityLoyalty.ct.accentColor
            }
        }
    }

    Item {
        width: 1
        height: 2
    }

    Repeater {
        model: 5

        Item {
            id: row

            required property int index
            readonly property var level: rootCityLoyalty.levels[index] ?? ({})

            width: rootCityLoyalty.width
            height: 24
            opacity: rootCityLoyalty.counts[index] > 0 ? 1 : 0.45

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 12
                height: 12
                radius: 3
                color: rootCityLoyalty.tone(row.index)
                border.width: row.index === 4 && rootCityLoyalty.ct.crt ? 1 : 0
                border.color: rootCityLoyalty.ct.accentColor
            }

            Text {
                x: 28
                anchors.verticalCenter: parent.verticalCenter
                text: row.level.name ?? ""
                textFormat: Text.PlainText
                color: rootCityLoyalty.ct.textColor
                font.family: rootCityLoyalty.ct.fontFamily
                font.pixelSize: rootCityLoyalty.ct.bodyPixelSize
                font.letterSpacing: 1
            }

            Text {
                x: 170
                width: 50
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignRight
                text: String(rootCityLoyalty.counts[row.index])
                color: rootCityLoyalty.ct.textColor
                font.family: rootCityLoyalty.ct.fontFamily
                font.pixelSize: rootCityLoyalty.ct.bodyPixelSize
            }

            Text {
                x: 250
                width: parent.width - x
                anchors.verticalCenter: parent.verticalCenter
                text: row.level.remark ?? ""
                textFormat: Text.PlainText
                color: rootCityLoyalty.ct.dimColor
                elide: Text.ElideRight
                font.family: rootCityLoyalty.ct.fontFamily
                font.pixelSize: rootCityLoyalty.ct.bodyPixelSize
            }
        }
    }
}
