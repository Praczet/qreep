import QtQuick

// A strip of sky: the horizon all the way round, north at both ends, east, south and
// west between. The sun sits where it is now, height above the horizon as height on
// the strip; the sun's path through today is dotted, and where
// it rises and sets is written under the horizon. Behind clouds the sun is dimmer.
// No Quickshell imports.
Item {
    id: rootWeatherSkyView

    required property QtObject wt
    required property QtObject sky
    property real latitude: 49.61
    property real longitude: 6.13
    property date now: new Date()
    property var sunrise: null
    property var sunset: null
    // 0 clear .. 1 fully overcast.
    property real cloudiness: 0

    readonly property real horizonY: height - 24
    // Today's highest sun reaches near the top, so a short winter arc still fills the
    // strip. Pixels per radian of altitude; never more than 15 degrees to the strip.
    readonly property real peak: {
        let best = 15 * Math.PI / 180;
        if (sunrise && sunset)
            for (let t = sunrise.getTime(); t <= sunset.getTime(); t += 20 * 60000)
                best = Math.max(best, sky.sun(new Date(t), latitude, longitude).altitude);
        return best;
    }
    readonly property real lift: (horizonY - 16) / peak
    readonly property var sunNow: sky.sun(now, latitude, longitude)

    function xOf(azimuth) {
        return width * (0.5 + azimuth / (2 * Math.PI));
    }

    function yOf(altitude) {
        return Math.max(10, horizonY - altitude * lift);
    }

    onNowChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()
    onCloudinessChanged: canvas.requestPaint()

    Canvas {
        id: canvas

        anchors.fill: parent

        onPaint: {
            const ctx = getContext("2d");
            const view = rootWeatherSkyView;
            const wt = view.wt;

            ctx.reset();

            // Horizon.
            ctx.strokeStyle = wt.lineColor;
            ctx.lineWidth = 1;
            ctx.beginPath();
            ctx.moveTo(0, view.horizonY + 0.5);
            ctx.lineTo(width, view.horizonY + 0.5);
            ctx.stroke();

            // Today's path of the sun, dotted, from a little before it rises.
            if (view.sunrise && view.sunset) {
                ctx.fillStyle = wt.faintColor;
                for (let t = view.sunrise.getTime() - 3600000; t <= view.sunset.getTime() + 3600000; t += 12 * 60000) {
                    const p = view.sky.sun(new Date(t), view.latitude, view.longitude);
                    if (p.altitude < 0)
                        continue;
                    ctx.beginPath();
                    ctx.arc(view.xOf(p.azimuth), view.yOf(p.altitude), 1.2, 0, 2 * Math.PI);
                    ctx.fill();
                }
            }

            // Everything under the horizon is only hinted at.
            ctx.save();
            ctx.beginPath();
            ctx.rect(0, 0, width, view.horizonY);
            ctx.clip();

            // The sun, with a glow, dimmer behind clouds.
            const sx = view.xOf(view.sunNow.azimuth);
            const sy = view.yOf(view.sunNow.altitude);
            const shine = 1 - 0.55 * view.cloudiness;
            const glow = ctx.createRadialGradient(sx, sy, 0, sx, sy, 34);

            glow.addColorStop(0, Qt.rgba(wt.sunColor.r, wt.sunColor.g, wt.sunColor.b, 0.45 * shine));
            glow.addColorStop(1, Qt.rgba(wt.sunColor.r, wt.sunColor.g, wt.sunColor.b, 0));
            ctx.fillStyle = glow;
            ctx.beginPath();
            ctx.arc(sx, sy, 34, 0, 2 * Math.PI);
            ctx.fill();
            ctx.fillStyle = Qt.rgba(wt.sunColor.r, wt.sunColor.g, wt.sunColor.b, 0.35 + 0.65 * shine);
            ctx.beginPath();
            ctx.arc(sx, sy, 10, 0, 2 * Math.PI);
            ctx.fill();

            ctx.restore();
        }
    }

    // The compass, faint, just above the horizon.
    Repeater {
        model: [{ at: 0.25, name: "E" }, { at: 0.5, name: "S" }, { at: 0.75, name: "W" }]

        Text {
            required property var modelData

            x: rootWeatherSkyView.width * modelData.at - width / 2
            y: rootWeatherSkyView.horizonY - height - 1
            text: modelData.name
            color: rootWeatherSkyView.wt.faintColor
            font.pixelSize: rootWeatherSkyView.wt.smallPixelSize - 1
        }
    }

    // Where and when the sun comes up and goes down.
    Repeater {
        model: [rootWeatherSkyView.sunrise, rootWeatherSkyView.sunset]

        Text {
            required property var modelData
            required property int index

            readonly property var at: modelData ? rootWeatherSkyView.sky.sun(modelData, rootWeatherSkyView.latitude, rootWeatherSkyView.longitude) : null

            visible: modelData !== null
            x: at ? Math.max(0, Math.min(rootWeatherSkyView.width - width, rootWeatherSkyView.xOf(at.azimuth) - width / 2)) : 0
            y: rootWeatherSkyView.horizonY + 5
            text: modelData ? (index === 0 ? "↑ " : "↓ ") + Qt.formatTime(modelData, "HH:mm") : ""
            color: rootWeatherSkyView.wt.dimColor
            font.pixelSize: rootWeatherSkyView.wt.smallPixelSize
            font.features: { "tnum": 1 }
        }
    }
}
