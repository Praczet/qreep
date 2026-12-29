import QtQuick
import QtQuick.Shapes

// Who is at home while they should be at work, as a wanted list on a CityTube. In the
// measures of the tube's picture, 276 x 296.
Item {
    id: rootCityWanted

    required property color tone
    required property real k
    // CityText.wanted(): { people: [{ who, where, face }], none, why, foot }
    property var list: null

    anchors.fill: parent

    component Words: Text {
        property real size: 13

        color: rootCityWanted.tone
        textFormat: Text.PlainText
        font.family: "Nimbus Sans Narrow"
        font.weight: Font.Bold
        font.pixelSize: size * rootCityWanted.k
        elide: Text.ElideRight
    }

    // A mugshot, 36 x 38: the lines that measure how tall, and one of three heads.
    component Mugshot: Item {
        id: shot

        property int face: 0
        property real size: rootCityWanted.k

        width: 36 * size
        height: 38 * size

        Repeater {
            model: 4

            Rectangle {
                required property int index

                y: (5 + 9 * index) * shot.size
                width: shot.width
                height: Math.max(1, 0.8 * shot.size)
                color: rootCityWanted.tone
                opacity: 0.3
            }
        }

        Shape {
            scale: shot.size
            transformOrigin: Item.TopLeft
            width: 36
            height: 38
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: -1
                fillColor: rootCityWanted.tone
                fillRule: ShapePath.WindingFill

                PathSvg {
                    path: "M11 14A7 8 0 1 1 25 14A7 8 0 1 1 11 14ZM3 38Q3 25 14 24H22Q33 25 33 38Z" + ["", "M7 9H29V11.5H7ZM12 9V2H24V9Z", "M13 4A5 4 0 1 1 23 4A5 4 0 1 1 13 4ZM9 12Q9 4 18 4Q27 4 27 12V20H25V12H11V20H9Z"][shot.face]
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            color: "transparent"
            border.width: Math.max(1, shot.size)
            border.color: rootCityWanted.tone
        }
    }

    Words {
        x: 20 * rootCityWanted.k
        y: 10 * rootCityWanted.k
        text: "WANTED"
        size: 34
        font.letterSpacing: 3 * rootCityWanted.k
    }

    Words {
        anchors.right: parent.right
        anchors.rightMargin: 20 * rootCityWanted.k
        y: 18 * rootCityWanted.k
        horizontalAlignment: Text.AlignRight
        text: "FOR NOT\nBEING AT WORK"
        size: 11
        opacity: 0.8
    }

    Column {
        x: 20 * rootCityWanted.k
        y: 58 * rootCityWanted.k
        width: 236 * rootCityWanted.k
        spacing: 9 * rootCityWanted.k

        Repeater {
            model: rootCityWanted.list ? rootCityWanted.list.people : []

            Item {
                id: person

                required property var modelData

                width: parent.width
                height: 38 * rootCityWanted.k

                Mugshot {
                    face: person.modelData.face
                }

                Words {
                    x: 46 * rootCityWanted.k
                    y: 2 * rootCityWanted.k
                    width: parent.width - x
                    text: person.modelData.who
                    size: 18
                }

                Words {
                    x: 46 * rootCityWanted.k
                    y: 22 * rootCityWanted.k
                    width: parent.width - x
                    text: person.modelData.where
                    size: 12
                    opacity: 0.8
                }
            }
        }
    }

    // Nobody: an empty frame, and why.
    Item {
        anchors.fill: parent
        visible: rootCityWanted.list !== null && rootCityWanted.list.people.length === 0

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 66 * rootCityWanted.k
            width: 84 * rootCityWanted.k
            height: 90 * rootCityWanted.k
            color: "transparent"
            border.width: 1.4 * rootCityWanted.k
            border.color: rootCityWanted.tone

            Repeater {
                model: 5

                Rectangle {
                    required property int index

                    y: (12 + 16 * index) * rootCityWanted.k
                    width: parent.width
                    height: Math.max(1, rootCityWanted.k)
                    color: rootCityWanted.tone
                    opacity: 0.3
                }
            }
        }

        Words {
            y: 170 * rootCityWanted.k
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: rootCityWanted.list ? rootCityWanted.list.none : ""
            size: 26
        }

        Words {
            y: 204 * rootCityWanted.k
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: rootCityWanted.list ? rootCityWanted.list.why : ""
            size: 14
            opacity: 0.8
        }
    }

    Rectangle {
        x: 20 * rootCityWanted.k
        y: 250 * rootCityWanted.k
        width: 236 * rootCityWanted.k
        height: 26 * rootCityWanted.k
        color: "transparent"
        border.width: 1.2 * rootCityWanted.k
        border.color: rootCityWanted.tone

        Words {
            anchors.centerIn: parent
            text: rootCityWanted.list ? rootCityWanted.list.foot : ""
        }
    }
}
