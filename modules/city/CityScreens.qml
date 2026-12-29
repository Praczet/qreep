import QtQuick

// Four of the city's screens, two by two. GovTube has the first, the statistics the second,
// the wanted list the third, Mr OnOne the fourth. One with nothing to show says so. While the AI is mayor it looks out of them.
Grid {
    id: rootCityScreens

    required property QtObject ct
    // CityText.broadcast(), or null when GovTube is dark.
    property var broadcast: null
    // CityText, and its statistics() or null.
    required property QtObject words
    property var stats: null
    // Its wanted(), or null.
    property var wanted: null
    // Its noone(), or null.
    property var noone: null
    // What the eyes say, three at a time.
    property var eyes: ["", "", ""]

    readonly property real tubeWidth: (width - spacing) / 2
    readonly property real tubeHeight: (height - spacing) / 2

    columns: 2
    spacing: ct.tubeGap

    CityBillboard {
        ct: rootCityScreens.ct
        channel: 1
        bootOrder: 3
        show: rootCityScreens.broadcast
        width: rootCityScreens.tubeWidth
        height: rootCityScreens.tubeHeight
    }

    // The status of the city.
    CityTube {
        ct: rootCityScreens.ct
        channel: 2
        bootOrder: 4
        live: rootCityScreens.ct.ai || rootCityScreens.stats !== null
        width: rootCityScreens.tubeWidth
        height: rootCityScreens.tubeHeight

        CityStats {
            visible: !rootCityScreens.ct.ai
            tone: rootCityScreens.ct.textColor
            k: parent.width / 276
            words: rootCityScreens.words
            stats: rootCityScreens.stats
        }

        CityEye {
            visible: rootCityScreens.ct.ai
            tone: rootCityScreens.ct.textColor
            k: parent.width / 276
            says: rootCityScreens.eyes[0]
            gaze: rootCityScreens.ct.gaze
            blinkTime: 3700
        }
    }

    // Who does not work.
    CityTube {
        ct: rootCityScreens.ct
        channel: 3
        bootOrder: 5
        live: rootCityScreens.ct.ai || rootCityScreens.wanted !== null
        width: rootCityScreens.tubeWidth
        height: rootCityScreens.tubeHeight

        CityWanted {
            visible: !rootCityScreens.ct.ai
            tone: rootCityScreens.ct.textColor
            k: parent.width / 276
            list: rootCityScreens.wanted
        }

        CityEye {
            visible: rootCityScreens.ct.ai
            tone: rootCityScreens.ct.textColor
            k: parent.width / 276
            says: rootCityScreens.eyes[1]
            gaze: rootCityScreens.ct.gaze
            blinkTime: 5100
        }
    }

    // Mr OnOne.
    CityTube {
        ct: rootCityScreens.ct
        channel: 4
        bootOrder: 6
        live: rootCityScreens.ct.ai || rootCityScreens.noone !== null
        width: rootCityScreens.tubeWidth
        height: rootCityScreens.tubeHeight

        CityWatched {
            visible: !rootCityScreens.ct.ai
            tone: rootCityScreens.ct.textColor
            dark: rootCityScreens.ct.crt ? rootCityScreens.ct.tubeGlassColor : rootCityScreens.ct.windowColor
            k: parent.width / 276
            file: rootCityScreens.noone
        }

        CityEye {
            visible: rootCityScreens.ct.ai
            tone: rootCityScreens.ct.textColor
            k: parent.width / 276
            says: rootCityScreens.eyes[2]
            gaze: rootCityScreens.ct.gaze
            blinkTime: 4300
        }
    }
}
