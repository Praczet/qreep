import QtQuick

// The next hours as a soft temperature line, the chance of rain as bars under it, and
// the night shaded. The warmest and coldest hours carry their temperature.
// No Quickshell imports.
Item {
    id: rootWeatherHours

    required property QtObject wt
    // [{ time: Date, temp, rain, day }]
    property var hours: []

    readonly property real plotTop: 16
    readonly property real plotBottom: height - 18
    readonly property real low: hours.length > 0 ? Math.min(...hours.map(hour => hour.temp)) : 0
    readonly property real high: hours.length > 0 ? Math.max(...hours.map(hour => hour.temp)) : 1
    readonly property int coldest: hours.findIndex(hour => hour.temp === low)
    readonly property int warmest: hours.findIndex(hour => hour.temp === high)

    function xAt(index) {
        return hours.length > 1 ? width * index / (hours.length - 1) : 0;
    }

    function yAt(temp) {
        const span = Math.max(2, high - low);
        return plotBottom - 6 - (temp - low) / span * (plotBottom - plotTop - 12);
    }

    onHoursChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()

    Canvas {
        id: canvas

        anchors.fill: parent

        onPaint: {
            const ctx = getContext("2d");
            const view = rootWeatherHours;
            const wt = view.wt;
            const list = view.hours;
            const step = list.length > 1 ? width / (list.length - 1) : width;

            ctx.reset();
            if (list.length < 2)
                return;

            // Night.
            ctx.fillStyle = wt.nightColor;
            for (let i = 0; i < list.length; i++) {
                if (!list[i].day)
                    ctx.fillRect(view.xAt(i) - step / 2, view.plotTop - 4, step, view.plotBottom - view.plotTop + 4);
            }

            // Rain.
            ctx.fillStyle = Qt.rgba(wt.rainColor.r, wt.rainColor.g, wt.rainColor.b, 0.4);
            for (let i = 0; i < list.length; i++) {
                const h = (list[i].rain || 0) / 100 * 18;
                if (h > 0.5)
                    ctx.fillRect(view.xAt(i) - step * 0.22, view.plotBottom - h, step * 0.44, h);
            }

            // Temperature, through the midpoints so it bends instead of zigzags.
            ctx.strokeStyle = wt.accentColor;
            ctx.lineWidth = 2;
            ctx.lineJoin = "round";
            ctx.beginPath();
            ctx.moveTo(view.xAt(0), view.yAt(list[0].temp));
            for (let i = 1; i < list.length - 1; i++) {
                const mx = (view.xAt(i) + view.xAt(i + 1)) / 2;
                const my = (view.yAt(list[i].temp) + view.yAt(list[i + 1].temp)) / 2;
                ctx.quadraticCurveTo(view.xAt(i), view.yAt(list[i].temp), mx, my);
            }
            ctx.lineTo(view.xAt(list.length - 1), view.yAt(list[list.length - 1].temp));
            ctx.stroke();
        }
    }

    // The warmest and the coldest hour.
    Repeater {
        model: rootWeatherHours.hours.length > 1 && rootWeatherHours.high - rootWeatherHours.low >= 1 ? [rootWeatherHours.warmest, rootWeatherHours.coldest] : []

        Text {
            required property int modelData
            required property int index

            readonly property var hour: rootWeatherHours.hours[modelData]

            x: Math.max(0, Math.min(rootWeatherHours.width - width, rootWeatherHours.xAt(modelData) - width / 2))
            y: index === 0 ? rootWeatherHours.yAt(hour.temp) - height - 2 : rootWeatherHours.yAt(hour.temp) + 3
            text: Math.round(hour.temp) + "°"
            color: rootWeatherHours.wt.dimColor
            font.pixelSize: rootWeatherHours.wt.smallPixelSize
        }
    }

    // "now", then every six hours.
    Repeater {
        model: rootWeatherHours.hours

        Text {
            required property var modelData
            required property int index

            visible: index === 0 || (index >= 3 && modelData.time.getHours() % 6 === 0)
            x: Math.max(0, Math.min(rootWeatherHours.width - width, rootWeatherHours.xAt(index) - width / 2))
            y: rootWeatherHours.height - height
            text: index === 0 ? "now" : Qt.formatTime(modelData.time, "HH")
            color: rootWeatherHours.wt.faintColor
            font.pixelSize: rootWeatherHours.wt.smallPixelSize
        }
    }
}
