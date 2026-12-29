import QtQuick

// The city in numbers, on a CityTube: how many are out at work (or have the light on), and
// two buildings, homes and offices, with as many windows lit as there are in the city.
// In the measures of the tube's picture, 276 x 296.
Item {
    id: rootCityStats

    required property color tone
    required property real k
    // CityText.statistics(): { label, count, sub, buildings: [{ name, share, says }], foot }
    property var stats: null
    // Counts up to it, and moves when it changes.
    property real counted: stats ? stats.count : 0

    required property QtObject words

    anchors.fill: parent

    Behavior on counted {
        NumberAnimation {
            duration: 1400
            easing.type: Easing.OutCubic
        }
    }

    component Words: Text {
        property real size: 13

        color: rootCityStats.tone
        textFormat: Text.PlainText
        font.family: "Nimbus Sans Narrow"
        font.weight: Font.Bold
        font.pixelSize: size * rootCityStats.k
    }

    Words {
        x: 20 * rootCityStats.k
        y: 16 * rootCityStats.k
        text: rootCityStats.stats ? rootCityStats.stats.label : ""
        opacity: 0.8
    }

    Words {
        x: 20 * rootCityStats.k
        y: 25 * rootCityStats.k
        width: 236 * rootCityStats.k
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: 10
        text: rootCityStats.words.thousands(Math.round(rootCityStats.counted))
        size: 58
        font.features: { "tnum": 1 }
    }

    Words {
        x: 20 * rootCityStats.k
        y: 98 * rootCityStats.k
        text: rootCityStats.stats ? rootCityStats.stats.sub : ""
        size: 15
    }

    Repeater {
        model: rootCityStats.stats ? rootCityStats.stats.buildings.length : 0

        Item {
            id: building

            required property int index

            readonly property var part: rootCityStats.stats?.buildings[index] ?? null
            readonly property var lit: rootCityStats.words.panes(part ? part.share : 0, 40)

            x: (20 + 124 * index) * rootCityStats.k
            y: 124 * rootCityStats.k
            width: 112 * rootCityStats.k
            height: 112 * rootCityStats.k

            // The roof and the walls.
            Rectangle {
                width: parent.width
                height: 86 * rootCityStats.k
                color: "transparent"
                border.width: 1.4 * rootCityStats.k
                border.color: rootCityStats.tone
            }

            Grid {
                x: 9 * rootCityStats.k
                y: 9 * rootCityStats.k
                columns: 8
                columnSpacing: 5 * rootCityStats.k
                rowSpacing: 6 * rootCityStats.k

                Repeater {
                    model: 40

                    Rectangle {
                        required property int index

                        width: 7.4 * rootCityStats.k
                        height: 8.8 * rootCityStats.k
                        color: rootCityStats.tone
                        opacity: building.lit[index] ? 1 : 0.16

                        // One after another, as people leave and come.
                        Behavior on opacity {
                            NumberAnimation {
                                duration: 300 + index * 40
                            }
                        }
                    }
                }
            }

            Words {
                y: 92 * rootCityStats.k
                text: building.part ? building.part.name : ""
                opacity: 0.8
            }

            Words {
                y: 92 * rootCityStats.k
                anchors.right: parent.right
                text: building.part ? building.part.says : ""
            }
        }
    }

    Rectangle {
        x: 20 * rootCityStats.k
        y: 250 * rootCityStats.k
        width: 236 * rootCityStats.k
        height: 26 * rootCityStats.k
        color: "transparent"
        border.width: 1.2 * rootCityStats.k
        border.color: rootCityStats.tone

        Words {
            anchors.centerIn: parent
            text: rootCityStats.stats ? rootCityStats.stats.foot : ""
        }
    }
}
