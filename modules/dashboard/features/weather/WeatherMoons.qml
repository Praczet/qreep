import QtQuick

// A lunar month in a row: fifteen moons two days apart, today's in the middle and the
// only one drawn in full, its phase named under it. No Quickshell imports.
Item {
    id: rootWeatherMoons

    required property QtObject wt
    required property QtObject sky
    property date now: new Date()

    readonly property int count: 15
    readonly property real step: width / count
    readonly property var today: sky.moonLight(now)

    height: wt.moonSize + 6 + nameText.implicitHeight

    Repeater {
        model: rootWeatherMoons.count

        WeatherMoon {
            required property int index

            readonly property var light: rootWeatherMoons.sky.moonLight(new Date(rootWeatherMoons.now.getTime() + (index - 7) * 2 * 86400000))

            x: rootWeatherMoons.step * (index + 0.5) - width / 2
            width: rootWeatherMoons.wt.moonSize
            height: width
            wt: rootWeatherMoons.wt
            fraction: light.fraction
            waxing: light.phase < 0.5
            opacity: index === 7 ? 1 : 0.22
        }
    }

    Text {
        id: nameText

        x: Math.max(0, Math.min(rootWeatherMoons.width - width, rootWeatherMoons.width / 2 - width / 2))
        y: rootWeatherMoons.wt.moonSize + 6
        text: rootWeatherMoons.sky.phaseName(rootWeatherMoons.today.phase)
        color: rootWeatherMoons.wt.dimColor
        font.pixelSize: rootWeatherMoons.wt.smallPixelSize
    }
}
