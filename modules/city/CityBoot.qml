import QtQuick

// What a screen shows until the city has answered: the sign of PraczetIndustry, and a
// machine that finds everything in order. The words are in clerk.json ("boot"); only
// the last line knows anything (ct.bootState).
Item {
    id: rootCityBoot

    required property QtObject ct
    // Which screen this is, for its own words and so that no two run in step.
    property int order: 0

    readonly property var voice: ct.bootWords ?? {}
    readonly property bool small: height < 400
    readonly property int textSize: small ? 11 : 14
    readonly property var lines: (voice.head ?? ["PRACZETBIOS"]).concat(((voice.checks ?? [])[order] ?? []).map(check => (check[0] + " ").padEnd(22, ".") + " " + check[1]))
    property int printed: 0
    // It stops short of the end, as they all do, until there is an answer.
    property real loaded: 0

    Timer {
        interval: rootCityBoot.ct.bootStep
        repeat: true
        running: rootCityBoot.printed < rootCityBoot.lines.length
        onTriggered: rootCityBoot.printed++
    }

    NumberAnimation on loaded {
        to: 0.99
        duration: rootCityBoot.ct.bootStep * (10 + rootCityBoot.order)
        easing.type: Easing.OutQuad
    }

    component Print: Text {
        color: rootCityBoot.ct.textColor
        textFormat: Text.PlainText
        font.family: "monospace"
        font.pixelSize: rootCityBoot.textSize
    }

    Column {
        anchors.centerIn: parent
        width: parent.width - (rootCityBoot.small ? 40 : 2 * rootCityBoot.ct.padding)
        spacing: rootCityBoot.small ? 12 : 30

        CityLogo {
            anchors.horizontalCenter: parent.horizontalCenter
            tone: rootCityBoot.ct.textColor
            size: Math.min(rootCityBoot.small ? 104 : 220, parent.width)

            NumberAnimation on opacity {
                from: 0
                to: 0.9
                duration: 420
            }
        }

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: rootCityBoot.small ? 2 : 6

            Repeater {
                model: rootCityBoot.lines

                Print {
                    required property int index
                    required property string modelData

                    // Hidden ones keep their place, so nothing moves.
                    opacity: index < rootCityBoot.printed ? 0.85 : 0
                    text: modelData
                }
            }

            Item {
                width: 1
                height: rootCityBoot.small ? 2 : 8
            }

            Rectangle {
                width: 31 * rootCityBoot.textSize * 0.6
                height: rootCityBoot.small ? 8 : 11
                color: "transparent"
                border.width: 1
                border.color: rootCityBoot.ct.dimColor

                Rectangle {
                    x: 2
                    y: 2
                    width: (parent.width - 4) * (rootCityBoot.ct.bootState === "answered" ? 1 : rootCityBoot.loaded)
                    height: parent.height - 4
                    color: rootCityBoot.ct.accentColor
                }
            }

            Print {
                text: (rootCityBoot.voice[rootCityBoot.ct.bootState] ?? "") + (cursor.on ? "_" : " ")
                color: rootCityBoot.ct.bootState === "failed" ? rootCityBoot.ct.warningColor : rootCityBoot.ct.accentColor

                Timer {
                    id: cursor

                    property bool on: true

                    interval: 330
                    repeat: true
                    running: true
                    onTriggered: on = !on
                }
            }
        }
    }
}
