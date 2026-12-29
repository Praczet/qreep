import QtQuick

// One of the four screens. The picture is 276 x 296, as GovTube's billboard is, and `k`
// makes it the size of the screen. One that is not `live` has no signal.
CityCard {
    id: rootCityTube

    property bool live: false
    default property alias picture: shown.data

    readonly property real k: Math.min(width / 276, height / 296)
    property color tone: ct.textColor

    radius: ct.tubeRadius
    border.color: ct.crt && live ? glow : ct.borderColor

    Item {
        id: shown

        anchors.centerIn: parent
        width: 276 * rootCityTube.k
        height: 296 * rootCityTube.k
        visible: rootCityTube.live
    }

    Item {
        anchors.fill: parent
        visible: !rootCityTube.live
        opacity: 0.55

        Text {
            x: 20 * rootCityTube.k
            y: 16 * rootCityTube.k
            text: "CH " + rootCityTube.channel
            color: rootCityTube.tone
            font.family: rootCityTube.ct.fontFamily
            font.pixelSize: 13 * rootCityTube.k
        }

        Text {
            anchors.centerIn: parent
            text: "NO SIGNAL"
            color: rootCityTube.tone
            font.family: "Nimbus Sans Narrow"
            font.weight: Font.Bold
            font.pixelSize: 24 * rootCityTube.k

            SequentialAnimation on opacity {
                running: rootCityTube.glowing && !rootCityTube.live
                loops: Animation.Infinite
                alwaysRunToEnd: true

                PropertyAction {
                    value: 1
                }

                PauseAnimation {
                    duration: 1400
                }

                PropertyAction {
                    value: 0
                }

                PauseAnimation {
                    duration: 700
                }

                PropertyAction {
                    value: 1
                }
            }
        }
    }
}
