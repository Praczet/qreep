import QtQuick

// The weather, as one card for the dashboard and the calendar page. Reads the answer
// core/WeatherService.qml last heard from Open-Meteo and fetches nothing.
//
// The sky behind the temperature: the sun where it is now, sunrise and sunset on the
// horizon. Then the moon through its month, the next 24 hours as a line, the week as
// bars on one scale, and how long the day is.
// No Quickshell imports: icons come in through `iconSource`, so it can be drawn offscreen.
Column {
    id: rootWeatherCard

    required property QtObject wt
    property var payload: null
    property string error: ""
    property string location: ""
    property real latitude: 49.61
    property real longitude: 6.13
    property date now: new Date()
    // A day to mark in the week (the calendar's chosen day), or null.
    property var selectedDate: null
    property bool showHours: true
    property var iconSource: name => ""

    readonly property var current: payload && payload.current ? payload.current : null
    readonly property var daily: payload && payload.daily ? payload.daily : ({})
    readonly property var hourly: payload && payload.hourly ? payload.hourly : ({})
    readonly property int code: current ? Number(current.weather_code) : 3
    readonly property var days: dailyRows()
    readonly property var hours: hourlyRows()
    readonly property real weekLow: days.length > 0 ? Math.min(...days.map(day => day.low)) : 0
    readonly property real weekHigh: days.length > 0 ? Math.max(...days.map(day => day.high)) : 1
    readonly property var sunrise: days.length > 0 ? days[0].sunrise : null
    readonly property var sunset: days.length > 0 ? days[0].sunset : null

    spacing: wt.sectionSpacing

    // For the words and the icon names.
    WeatherService {
        id: words
    }

    WeatherSky {
        id: skyMath
    }

    Text {
        visible: rootWeatherCard.current === null
        width: parent.width
        text: rootWeatherCard.error.length > 0 ? rootWeatherCard.error : "No weather yet. It is asking."
        color: rootWeatherCard.error.length > 0 ? rootWeatherCard.wt.errorColor : rootWeatherCard.wt.dimColor
        font.pixelSize: rootWeatherCard.wt.bodyPixelSize
        wrapMode: Text.Wrap
    }

    // --- the sky, and the weather now in front of it ----------------------------------------
    Item {
        visible: rootWeatherCard.current !== null
        width: parent.width
        height: rootWeatherCard.wt.skyHeight

        WeatherSkyView {
            anchors.fill: parent
            wt: rootWeatherCard.wt
            sky: skyMath
            latitude: rootWeatherCard.latitude
            longitude: rootWeatherCard.longitude
            now: rootWeatherCard.now
            sunrise: rootWeatherCard.sunrise
            sunset: rootWeatherCard.sunset
            cloudiness: rootWeatherCard.cloudiness(rootWeatherCard.code)
        }

        Text {
            id: placeText

            text: rootWeatherCard.location
            color: rootWeatherCard.wt.dimColor
            font.pixelSize: rootWeatherCard.wt.smallPixelSize + 1
        }

        Row {
            y: placeText.height + 4
            spacing: 10

            Image {
                anchors.verticalCenter: parent.verticalCenter
                width: rootWeatherCard.wt.heroIconSize
                height: width
                source: rootWeatherCard.iconSource(words.iconName(rootWeatherCard.code, rootWeatherCard.current ? Number(rootWeatherCard.current.is_day) === 1 : true))
                sourceSize.width: width
                sourceSize.height: height
            }

            Text {
                text: rootWeatherCard.current ? Math.round(Number(rootWeatherCard.current.temperature_2m)) + "°" : ""
                color: rootWeatherCard.wt.textColor
                font.pixelSize: rootWeatherCard.wt.heroPixelSize
                font.weight: Font.Light
            }
        }

        Column {
            anchors.right: parent.right
            y: placeText.height + 10
            spacing: 3

            Text {
                anchors.right: parent.right
                text: words.conditionText(rootWeatherCard.code)
                color: rootWeatherCard.wt.textColor
                font.pixelSize: rootWeatherCard.wt.titlePixelSize
            }

            Text {
                anchors.right: parent.right
                visible: text.length > 0
                text: rootWeatherCard.feelsText()
                color: rootWeatherCard.wt.dimColor
                font.pixelSize: rootWeatherCard.wt.bodyPixelSize
            }

            Text {
                anchors.right: parent.right
                text: rootWeatherCard.windText()
                color: rootWeatherCard.wt.dimColor
                font.pixelSize: rootWeatherCard.wt.bodyPixelSize
            }
        }
    }

    // --- the moon, through its month ---------------------------------------------------------
    WeatherMoons {
        visible: rootWeatherCard.current !== null
        width: parent.width
        wt: rootWeatherCard.wt
        sky: skyMath
        now: rootWeatherCard.now
    }

    // --- the next hours -----------------------------------------------------------------------
    WeatherHours {
        visible: rootWeatherCard.showHours && rootWeatherCard.hours.length > 1
        width: parent.width
        height: rootWeatherCard.wt.hoursHeight
        wt: rootWeatherCard.wt
        hours: rootWeatherCard.hours
    }

    // --- the week -----------------------------------------------------------------------------
    Column {
        visible: rootWeatherCard.days.length > 0
        width: parent.width

        Repeater {
            model: rootWeatherCard.days

            WeatherDay {
                required property var modelData
                required property int index

                width: parent.width
                wt: rootWeatherCard.wt
                name: index === 0 ? "Today" : Qt.formatDate(modelData.date, "ddd")
                icon: rootWeatherCard.iconSource(words.iconName(modelData.code, true))
                rain: modelData.rain
                low: modelData.low
                high: modelData.high
                weekLow: rootWeatherCard.weekLow
                weekHigh: rootWeatherCard.weekHigh
                selected: rootWeatherCard.selectedDate !== null && rootWeatherCard.sameDay(modelData.date, rootWeatherCard.selectedDate)
                current: index === 0 && rootWeatherCard.current ? Number(rootWeatherCard.current.temperature_2m) : NaN
            }
        }
    }

    Text {
        visible: text.length > 0
        width: parent.width
        text: rootWeatherCard.daylightText()
        color: rootWeatherCard.wt.faintColor
        font.pixelSize: rootWeatherCard.wt.smallPixelSize + 1
        wrapMode: Text.Wrap
    }

    // --- reading the answer -----------------------------------------------------------------------
    // "2026-12-22T08:31" has no zone: JavaScript reads it as local time, which is what
    // Open-Meteo sends with a timezone set.
    function localDate(text) {
        return text ? new Date(String(text).length === 10 ? text + "T00:00:00" : text) : null;
    }

    function dailyRows() {
        const times = Array.isArray(daily.time) ? daily.time : [];
        const rows = [];

        for (let i = 0; i < Math.min(7, times.length); i++) {
            rows.push({
                date: localDate(times[i]),
                code: Number((daily.weather_code || [])[i] ?? 3),
                low: Number((daily.temperature_2m_min || [])[i] ?? 0),
                high: Number((daily.temperature_2m_max || [])[i] ?? 0),
                rain: Number((daily.precipitation_probability_max || [])[i] ?? 0),
                sunrise: localDate((daily.sunrise || [])[i]),
                sunset: localDate((daily.sunset || [])[i])
            });
        }
        return rows;
    }

    // From the hour we are in, 25 points: now and the next 24 hours.
    function hourlyRows() {
        const times = Array.isArray(hourly.time) ? hourly.time : [];
        const startOfHour = new Date(now.getFullYear(), now.getMonth(), now.getDate(), now.getHours());
        const rows = [];

        for (let i = 0; i < times.length && rows.length < 25; i++) {
            const time = localDate(times[i]);
            if (time < startOfHour)
                continue;
            rows.push({
                time: time,
                temp: Number((hourly.temperature_2m || [])[i] ?? 0),
                rain: Number((hourly.precipitation_probability || [])[i] ?? 0),
                day: Number((hourly.is_day || [])[i] ?? 1) === 1
            });
        }
        return rows;
    }

    function sameDay(a, b) {
        return a && b && a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
    }

    function cloudiness(weatherCode) {
        if (weatherCode === 0)
            return 0;
        if (weatherCode <= 2)
            return 0.35;
        if (weatherCode === 3 || weatherCode === 45 || weatherCode === 48)
            return 0.8;
        return 1;
    }

    function feelsText() {
        if (!current || current.apparent_temperature === undefined)
            return "";
        const feels = Math.round(Number(current.apparent_temperature));
        return feels === Math.round(Number(current.temperature_2m)) ? "" : "feels like " + feels + "°";
    }

    function windText() {
        if (!current)
            return "";
        const speed = Math.round(Number(current.wind_speed_10m));
        if (speed < 2)
            return "no wind";
        const from = Number(current.wind_direction_10m);
        const names = ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"];
        const name = Number.isFinite(from) ? " from the " + names[Math.round(from / 45) % 8] : "";
        return "wind " + speed + " km/h" + name;
    }

    function lengthText(minutes) {
        return Math.floor(minutes / 60) + " h " + Math.round(minutes % 60) + " min";
    }

    function daylightText() {
        if (days.length === 0 || !sunrise || !sunset)
            return "";
        const today = (sunset - sunrise) / 60000;
        const parts = [lengthText(today) + " of daylight"];

        if (days.length > 1 && days[1].sunrise && days[1].sunset) {
            const change = Math.round((days[1].sunset - days[1].sunrise) / 60000 - today);
            if (change !== 0)
                parts[0] += ", " + (change > 0 ? "+" : "−") + Math.abs(change) + " min tomorrow";
        }
        return parts.join("  ·  ");
    }
}
