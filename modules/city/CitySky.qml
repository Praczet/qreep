import QtQuick
import "../dashboard/features/weather" as Weather

// The sky there: the weather, the moon in its phase, how far the season is, and at the
// foot which lights are on. A part the scene does not have is left out.
CityCard {
    id: rootCitySky

    required property QtObject words
    required property var report

    readonly property var weather: report.weather || null
    readonly property var there: weather ? weather.there : null
    readonly property var here: weather ? weather.here : null
    readonly property var moon: report.moon || null
    readonly property var planet: report.planet || null
    // What the AI says instead (lies.json), or null.
    property var lie: null
    readonly property var lamps: lie ? (lie.lamps || []).map(lamp => ({ label: lamp.label, share: lamp.percent / 100, says: lamp.says })) : [
        { label: "Neon", part: report.neon || null },
        { label: "Homes lit", part: report.windows || null }
    ].filter(lamp => lamp.part && lamp.part.of > 0).map(lamp => ({ label: lamp.label, share: (lamp.part.on ?? lamp.part.lit) / lamp.part.of, says: words.lamps(lamp.part) }))
    readonly property string off: lie ? lie.foot || "" : words.switchedOff(report.switches)

    channel: 7

    Column {
        x: rootCitySky.ct.padding
        y: rootCitySky.ct.padding
        width: parent.width - rootCitySky.ct.padding * 2
        spacing: 34

        Column {
            width: parent.width
            spacing: 2

            Text {
                width: parent.width
                text: rootCitySky.lie ? rootCitySky.lie.title : rootCitySky.report.scene ? rootCitySky.words.title(rootCitySky.report.scene.name) : ""
                textFormat: Text.PlainText
                color: rootCitySky.ct.dimColor
                font.family: rootCitySky.ct.fontFamily
                font.pixelSize: rootCitySky.ct.bodyPixelSize
                elide: Text.ElideRight
            }

            Item {
                visible: rootCitySky.weather !== null
                width: parent.width
                height: degrees.height

                Text {
                    id: degrees

                    text: rootCitySky.lie ? rootCitySky.lie.degrees : rootCitySky.there ? rootCitySky.words.degrees(rootCitySky.there.temperature) : ""
                    color: rootCitySky.ct.textColor
                    font.family: rootCitySky.ct.fontFamily
                    font.pixelSize: rootCitySky.ct.heroPixelSize
                    font.weight: Font.Light
                }

                // A scene on Earth has your own weather: once is enough.
                Text {
                    visible: rootCitySky.planet !== null && text.length > 0
                    anchors.left: degrees.right
                    anchors.leftMargin: 6
                    anchors.baseline: degrees.baseline
                    text: rootCitySky.lie ? rootCitySky.lie.here || "" : rootCitySky.here && rootCitySky.here.temperature !== null ? rootCitySky.words.degrees(rootCitySky.here.temperature) + " here" : ""
                    color: rootCitySky.ct.dimColor
                    font.family: rootCitySky.ct.fontFamily
                    font.pixelSize: rootCitySky.ct.bodyPixelSize
                }

                Column {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3

                    Text {
                        anchors.right: parent.right
                        text: rootCitySky.lie ? rootCitySky.lie.condition : rootCitySky.there ? rootCitySky.words.title(rootCitySky.there.condition) : ""
                        color: rootCitySky.ct.textColor
                        font.family: rootCitySky.ct.fontFamily
                        font.pixelSize: rootCitySky.ct.bodyPixelSize + 2
                    }

                    Text {
                        anchors.right: parent.right
                        text: rootCitySky.lie ? rootCitySky.lie.wind : rootCitySky.weather ? "wind " + Math.round(rootCitySky.weather.wind || 0) + " km/h" : ""
                        color: rootCitySky.ct.dimColor
                        font.family: rootCitySky.ct.fontFamily
                        font.pixelSize: rootCitySky.ct.bodyPixelSize - 1
                    }
                }
            }
        }

        Row {
            visible: rootCitySky.moon !== null
            spacing: 22

            Item {
                visible: rootCitySky.lie !== null
                width: rootCitySky.ct.moonSize
                height: width

                CityEye {
                    tone: rootCitySky.ct.textColor
                    k: parent.width / 180
                    gaze: rootCitySky.ct.gaze
                }
            }

            Weather.WeatherMoon {
                id: disc

                visible: rootCitySky.lie === null

                // It paints itself when the moon changes, not when the colours do.
                readonly property color light: rootCitySky.ct.moonColor

                onLightChanged: requestPaint()
                width: rootCitySky.ct.moonSize
                height: width
                wt: rootCitySky.ct
                fraction: rootCitySky.moon ? rootCitySky.moon.lit : 0
                waxing: rootCitySky.moon ? rootCitySky.moon.waxing : true
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3

                Text {
                    text: rootCitySky.lie ? rootCitySky.lie.moon : rootCitySky.moon && rootCitySky.moon.name ? rootCitySky.moon.name : "The Moon"
                    textFormat: Text.PlainText
                    color: rootCitySky.ct.textColor
                    font.family: rootCitySky.ct.fontFamily
                    font.pixelSize: rootCitySky.ct.bodyPixelSize + 2
                }

                Text {
                    text: rootCitySky.lie ? rootCitySky.lie.phase : rootCitySky.moon ? rootCitySky.words.moon(rootCitySky.moon.lit, rootCitySky.moon.waxing) : ""
                    color: rootCitySky.ct.dimColor
                    font.family: rootCitySky.ct.fontFamily
                    font.pixelSize: rootCitySky.ct.bodyPixelSize - 1
                }
            }
        }

        Column {
            visible: rootCitySky.planet !== null
            width: parent.width
            spacing: 14

            Text {
                text: rootCitySky.lie ? rootCitySky.lie.season : rootCitySky.planet ? rootCitySky.words.season(rootCitySky.planet.season, rootCitySky.planet.through) : ""
                textFormat: Text.PlainText
                color: rootCitySky.ct.textColor
                font.family: rootCitySky.ct.fontFamily
                font.pixelSize: rootCitySky.ct.bodyPixelSize + 2
            }

            Rectangle {
                width: parent.width
                height: 4
                radius: 2
                color: rootCitySky.ct.trackColor

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    x: (parent.width - width) * (rootCitySky.lie ? rootCitySky.lie.through : rootCitySky.planet ? rootCitySky.planet.through : 0)
                    width: 12
                    height: 12
                    radius: 6
                    color: rootCitySky.ct.accentColor
                }
            }
        }
    }

    // The foot.
    Column {
        x: rootCitySky.ct.padding
        width: parent.width - rootCitySky.ct.padding * 2
        anchors.bottom: parent.bottom
        anchors.bottomMargin: rootCitySky.ct.padding
        spacing: 10

        Repeater {
            model: rootCitySky.lamps

            Item {
                id: lamp

                required property var modelData

                width: parent.width
                height: lampLabel.implicitHeight

                Text {
                    id: lampLabel

                    text: lamp.modelData.label
                    color: rootCitySky.ct.dimColor
                    font.family: rootCitySky.ct.fontFamily
                    font.pixelSize: rootCitySky.ct.bodyPixelSize - 1
                }

                Rectangle {
                    x: 90
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - x - 80
                    height: 4
                    radius: 2
                    color: rootCitySky.ct.trackColor

                    Rectangle {
                        width: parent.width * Math.min(1, lamp.modelData.share)
                        height: parent.height
                        radius: 2
                        color: rootCitySky.ct.accentColor
                    }
                }

                Text {
                    anchors.right: parent.right
                    text: lamp.modelData.says
                    color: rootCitySky.ct.textColor
                    font.family: rootCitySky.ct.fontFamily
                    font.pixelSize: rootCitySky.ct.bodyPixelSize - 1
                }
            }
        }

        Text {
            visible: rootCitySky.off.length > 0
            width: parent.width
            text: rootCitySky.off
            textFormat: Text.PlainText
            color: rootCitySky.ct.faintColor
            font.family: rootCitySky.ct.fontFamily
            font.pixelSize: rootCitySky.ct.bodyPixelSize - 1
            elide: Text.ElideRight
        }
    }
}
