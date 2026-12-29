import QtQuick

// Today in the city: the 24 hours as a line with a mark for now, what goes on and what
// is still to come, and below it, quietly, the next thing after today. It has the look
// of the calendar's day card (CalendarDay.qml), which belongs to calendar events.
CityCard {
    id: rootCityToday

    required property QtObject words
    required property var report
    required property date now

    // What the AI says instead (lies.json), or null, and since when.
    property var lie: null
    property date liedAt: now

    readonly property var entries: lie ? words.liedToday(lie, liedAt) : words.today(report, now)
    readonly property var later: lie ? [] : words.later(report, now)
    readonly property var signs: words.signs(report)

    channel: 6

    Flickable {
        anchors.fill: parent
        anchors.margins: rootCityToday.ct.padding
        anchors.bottomMargin: rootCityToday.ct.padding + (foot.visible ? foot.height + 18 : 0)
        contentHeight: body.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: body

            width: parent.width
            spacing: 18

            Text {
                text: rootCityToday.lie ? rootCityToday.lie.title : rootCityToday.entries.length === 0 ? "Nothing more today" : "Today in the city"
                textFormat: Text.PlainText
                color: rootCityToday.ct.dimColor
                font.family: rootCityToday.ct.fontFamily
                font.pixelSize: rootCityToday.ct.bodyPixelSize
            }

            // The day as a line of hours.
            Item {
                width: parent.width
                height: 44

                Rectangle {
                    id: track

                    y: 6
                    width: parent.width
                    height: 18
                    radius: 5
                    color: rootCityToday.ct.trackColor
                }

                Repeater {
                    model: rootCityToday.entries

                    Rectangle {
                        required property var modelData

                        readonly property real from: rootCityToday.words.dayShare(modelData.start || rootCityToday.now, rootCityToday.now)
                        // What is still to come does not say how long it takes.
                        readonly property real to: modelData.end ? rootCityToday.words.dayShare(modelData.end, rootCityToday.now) : from

                        x: Math.min(track.width - width, track.width * from)
                        y: track.y
                        width: Math.max(6, track.width * (to - from))
                        height: track.height
                        radius: Math.min(5, width / 2)
                        color: rootCityToday.toneOf(modelData)
                        opacity: 0.85
                    }
                }

                Rectangle {
                    x: track.width * rootCityToday.words.dayShare(rootCityToday.now, rootCityToday.now) - 1
                    y: track.y - 5
                    width: 2
                    height: track.height + 10
                    radius: 1
                    color: rootCityToday.ct.textColor
                }

                Repeater {
                    model: 9

                    Text {
                        required property int index

                        x: Math.max(0, Math.min(track.width - width, track.width * index / 8 - width / 2))
                        y: track.y + track.height + 5
                        text: index * 3
                        color: rootCityToday.ct.faintColor
                        font.family: rootCityToday.ct.fontFamily
                        font.pixelSize: rootCityToday.ct.smallPixelSize
                    }
                }
            }

            Column {
                width: parent.width
                spacing: 14

                Repeater {
                    model: rootCityToday.entries

                    CityEvent {
                        required property var modelData

                        width: parent.width
                        ct: rootCityToday.ct
                        when: modelData.start ? rootCityToday.words.clock(modelData.start) : "now"
                        until: modelData.end ? rootCityToday.words.clock(modelData.end) : ""
                        title: modelData.title
                        meta: modelData.meta
                        note: modelData.note ?? rootCityToday.words.entryNote(modelData, rootCityToday.now)
                        tone: rootCityToday.toneOf(modelData)
                        lit: modelData.lit
                    }
                }
            }

            Column {
                visible: rootCityToday.later.length > 0
                width: parent.width
                spacing: 10
                topPadding: 8

                Text {
                    text: "COMING UP"
                    color: rootCityToday.ct.faintColor
                    font.family: rootCityToday.ct.fontFamily
                    font.pixelSize: rootCityToday.ct.smallPixelSize
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.4
                }

                Repeater {
                    model: rootCityToday.later

                    Row {
                        id: quiet

                        required property var modelData

                        spacing: 14

                        Text {
                            width: 150
                            text: rootCityToday.words.day(quiet.modelData.start, rootCityToday.now) + "  " + rootCityToday.words.clock(quiet.modelData.start)
                            color: rootCityToday.ct.dimColor
                            font.family: rootCityToday.ct.fontFamily
                            font.pixelSize: rootCityToday.ct.bodyPixelSize - 1
                            font.features: { "tnum": 1 }
                        }

                        Text {
                            text: quiet.modelData.title
                            textFormat: Text.PlainText
                            color: rootCityToday.ct.textColor
                            font.family: rootCityToday.ct.fontFamily
                            font.pixelSize: rootCityToday.ct.bodyPixelSize
                        }
                    }
                }
            }
        }
    }

    // The foot: what the signs say now, all of them, as they are all up at once.
    Column {
        id: foot

        visible: rootCityToday.signs.length > 0
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: rootCityToday.ct.padding
        spacing: 12

        Text {
            text: rootCityToday.ct.ai ? "I SAY" : "THE SIGNS SAY"
            color: rootCityToday.ct.faintColor
            font.family: rootCityToday.ct.fontFamily
            font.pixelSize: rootCityToday.ct.smallPixelSize
            font.weight: Font.DemiBold
            font.letterSpacing: 1.4
        }

        // A count and not the list, so that new words fade in on the row that is there.
        Repeater {
            model: rootCityToday.signs.length

            CitySign {
                required property int index

                readonly property var sign: rootCityToday.signs[index] || null

                width: foot.width
                ct: rootCityToday.ct
                who: sign ? sign.who : ""
                words: sign ? sign.words : ""
                small: sign ? sign.small : ""
            }
        }
    }

    function toneOf(entry) {
        return entry.color.length > 0 && !ct.crt ? entry.color : ct.eventColor;
    }
}
