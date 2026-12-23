import QtQuick

// One ink of a project sheet: its name standing on the horizon, an emblem behind it, the
// date and the tags it files under. Two passes like PlatenCalendarPrint.
Item {
    id: rootPlatenProjectPrint

    required property QtObject pt
    required property date day
    required property bool spot
    required property real side
    // The template: header.title, header.subtitle, header.emblem ("sunrise" | "dots" | "clock" |
    // "seal" | "balloon" | "tiles" | "none"), tags.
    required property var template

    readonly property var header: template.header || {}
    readonly property var words: Qt.locale(pt.calendarLocale)
    readonly property real span: width - 2 * side
    readonly property real horizon: height - 64
    readonly property bool stamped: ["clock", "seal", "balloon", "tiles"].indexOf(header.emblem) >= 0
    readonly property real stampSize: Math.min(210, horizon - 90)

    component Caps: Text {
        color: "black"
        textFormat: Text.PlainText
        font.family: rootPlatenProjectPrint.pt.calendarCapsFamily
        font.pixelSize: 28
        font.letterSpacing: 3
    }

    PlatenEmblem {
        x: parent.width - rootPlatenProjectPrint.side - width
        y: rootPlatenProjectPrint.horizon - height - 14
        width: rootPlatenProjectPrint.stampSize
        height: width
        visible: rootPlatenProjectPrint.spot && rootPlatenProjectPrint.stamped
        kind: rootPlatenProjectPrint.stamped ? rootPlatenProjectPrint.header.emblem : ""
    }

    // The colour: a sun coming up, or a field of dots.
    Item {
        id: sky

        x: rootPlatenProjectPrint.side
        y: 72
        width: rootPlatenProjectPrint.span
        height: rootPlatenProjectPrint.horizon - y
        clip: true
        visible: rootPlatenProjectPrint.spot

        readonly property real sunX: width - 190
        readonly property real sunRadius: Math.min(92, height * 0.42)

        Repeater {
            model: rootPlatenProjectPrint.header.emblem === "sunrise" ? 13 : 0

            Item {
                required property int index

                x: sky.sunX
                y: sky.height
                rotation: -90 + index * 15

                // Long and short rays in turn, fading into dots.
                Rectangle {
                    x: -width / 2
                    y: -sky.sunRadius - 18 - height
                    width: 13
                    height: parent.index % 2 === 0 ? 100 : 58
                    gradient: Gradient {
                        GradientStop { position: 0; color: "#38000000" }
                        GradientStop { position: 0.75; color: "#ff000000" }
                    }
                }
            }
        }
        Rectangle {
            x: sky.sunX - width / 2
            y: sky.height - height / 2
            width: sky.sunRadius * 2
            height: width
            radius: width / 2
            visible: rootPlatenProjectPrint.header.emblem === "sunrise"
            color: "black"
        }
        Rectangle {
            anchors.fill: parent
            anchors.topMargin: 20
            visible: rootPlatenProjectPrint.header.emblem === "dots"
            gradient: Gradient {
                orientation: Gradient.Horizontal

                GradientStop { position: 0; color: "#10000000" }
                GradientStop { position: 1; color: "#c0000000" }
            }
        }
    }

    Item {
        anchors.fill: parent
        visible: !rootPlatenProjectPrint.spot

        Rectangle {
            x: rootPlatenProjectPrint.side
            y: 22
            width: rootPlatenProjectPrint.span
            height: 5
            color: "black"
        }
        Caps {
            x: rootPlatenProjectPrint.side
            y: 36
            text: String(rootPlatenProjectPrint.header.subtitle || "Project notes").toUpperCase()
        }
        Caps {
            x: parent.width - rootPlatenProjectPrint.side - width + font.letterSpacing
            y: 36
            text: rootPlatenProjectPrint.words.toString(rootPlatenProjectPrint.day, "ddd d MMM yyyy").replace(/\./g, "").toUpperCase()
        }
        Text {
            id: name

            // The letters stand on the line: Bebas has no descent to speak of below its baseline.
            x: rootPlatenProjectPrint.side - 4
            y: rootPlatenProjectPrint.horizon - baselineOffset + 2
            width: rootPlatenProjectPrint.span - (rootPlatenProjectPrint.stamped ? rootPlatenProjectPrint.stampSize + 24 : 0)
            color: "black"
            textFormat: Text.PlainText
            text: String(rootPlatenProjectPrint.header.title || rootPlatenProjectPrint.template.title || "").toUpperCase()
            font.family: rootPlatenProjectPrint.pt.calendarCapsFamily
            font.pixelSize: 232
            font.letterSpacing: 4
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 40
        }
        Rectangle {
            x: rootPlatenProjectPrint.side
            y: rootPlatenProjectPrint.horizon
            width: rootPlatenProjectPrint.span
            height: 6
            color: "black"
        }
        Caps {
            x: rootPlatenProjectPrint.side
            y: rootPlatenProjectPrint.horizon + 18
            width: rootPlatenProjectPrint.span
            elide: Text.ElideRight
            text: (Array.isArray(rootPlatenProjectPrint.template.tags) ? rootPlatenProjectPrint.template.tags : []).join("   ").toUpperCase()
        }
    }
}
