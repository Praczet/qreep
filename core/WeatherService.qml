import QtQuick
import Quickshell
import Quickshell.Io

// The one place that asks for weather. The dashboard block reads `payload` (the
// whole answer, seven-day forecast included); whoever lives outside Qreep (Mox,
// for now) reads a file. It asks Open-Meteo every 30 minutes and leaves a small
// snapshot at
// ~/.cache/qreep/weather/current.json. The file holds a coarse condition, the
// temperature, wind speed and the direction it comes from, and day/night. No
// location, on purpose. (The wind direction is for plants' wallpaper, so hair
// blows the right way. Yes, really.)
//
// Location comes from settings.json (weather.latitude, weather.longitude,
// weather.timezone) and defaults to Luxembourg.
QtObject {
    id: rootWeatherService

    property QtObject config: null

    readonly property real latitude: numberSetting("weather.latitude", 49.61, -90, 90)
    readonly property real longitude: numberSetting("weather.longitude", 6.13, -180, 180)
    readonly property string timezone: {
        const value = config ? config.get("weather.timezone", "Europe/Luxembourg") : "Europe/Luxembourg";
        return typeof value === "string" && value.length > 0 ? value : "Europe/Luxembourg";
    }
    readonly property bool enabled: config ? config.bool("weather.enabled", true) : true
    readonly property int refreshMs: 1800000
    readonly property string stateDir: Quickshell.env("HOME") + "/.cache/qreep/weather"
    readonly property string snapshotPath: stateDir + "/current.json"
    readonly property string requestUrl: "https://api.open-meteo.com/v1/forecast"
        + "?latitude=" + encodeURIComponent(latitude)
        + "&longitude=" + encodeURIComponent(longitude)
        + "&current=temperature_2m,apparent_temperature,weather_code,wind_speed_10m,wind_direction_10m,is_day"
        + "&hourly=temperature_2m,precipitation_probability,is_day"
        + "&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset"
        + "&forecast_days=7"
        + "&timezone=" + encodeURIComponent(timezone)
        + "&wind_speed_unit=kmh"

    property var snapshot: null
    property var payload: null
    property string lastError: ""
    readonly property bool loading: fetchRunner.running

    function numberSetting(key, fallback, minimum, maximum) {
        const value = config ? Number(config.get(key, fallback)) : fallback;
        return Number.isFinite(value) && value >= minimum && value <= maximum ? value : fallback;
    }

    // WMO weather codes folded into the few groups anyone reacts to.
    function conditionGroup(code) {
        if (code === 0)
            return "clear";
        if (code === 1 || code === 2)
            return "partly-cloudy";
        if (code === 3)
            return "overcast";
        if (code === 45 || code === 48)
            return "fog";
        if (code >= 51 && code <= 57)
            return "drizzle";
        if (code >= 61 && code <= 67)
            return "rain";
        if ((code >= 71 && code <= 77) || code === 85 || code === 86)
            return "snow";
        if (code >= 80 && code <= 82)
            return "showers";
        if (code >= 95 && code <= 99)
            return "storm";
        return "unknown";
    }

    function refresh() {
        if (!enabled || fetchRunner.running)
            return;
        fetchRunner.command = ["curl", "-fsS", "--max-time", "10", requestUrl];
        fetchRunner.running = true;
    }

    // For readers that just appeared: the timer sleeps when the laptop does.
    function refreshIfStale() {
        const fetchedAt = snapshot ? Date.parse(snapshot.fetchedAt) : 0;
        if (Date.now() - fetchedAt >= refreshMs)
            refresh();
    }

    function applyOutput(stdoutText, stderrText, exitCode) {
        if (exitCode !== 0) {
            lastError = String(stderrText || "curl exited with code " + exitCode).trim();
            return;
        }
        try {
            const answer = JSON.parse(String(stdoutText || "{}"));
            const current = answer && answer.current ? answer.current : null;
            const code = current ? Number(current.weather_code) : NaN;
            const temperature = current ? Number(current.temperature_2m) : NaN;
            if (!Number.isFinite(code) || !Number.isFinite(temperature))
                throw new Error("no current weather in the answer");
            const wind = Number(current.wind_speed_10m);
            const windFrom = Number(current.wind_direction_10m);
            snapshot = {
                schemaVersion: 1,
                fetchedAt: new Date().toISOString(),
                condition: conditionGroup(code),
                temperatureC: Math.round(temperature * 10) / 10,
                windKmh: Number.isFinite(wind) ? Math.round(wind) : null,
                // Degrees the wind comes from: 0 north, 90 east. Optional for readers.
                windDirectionDeg: Number.isFinite(windFrom) ? Math.round(windFrom) % 360 : null,
                isDay: Number(current.is_day) === 1
            };
            payload = answer;
            lastError = "";
            writeSnapshot();
        } catch (error) {
            lastError = "weather: " + error;
        }
    }

    function writeSnapshot() {
        if (!snapshot)
            return;
        if (!dirReady) {
            mkdirRunner.running = true;
            return;
        }
        snapshotFile.setText(JSON.stringify(snapshot, null, 2) + "\n");
    }

    property bool dirReady: false

    readonly property Process mkdirRunner: Process {
        command: ["mkdir", "-p", rootWeatherService.stateDir]
        onExited: exitCode => {
            rootWeatherService.dirReady = exitCode === 0;
            if (rootWeatherService.dirReady)
                rootWeatherService.writeSnapshot();
            else
                rootWeatherService.lastError = "weather: cannot create " + rootWeatherService.stateDir;
        }
    }

    readonly property FileView snapshotFile: FileView {
        path: rootWeatherService.snapshotPath
        atomicWrites: true
        printErrors: false
    }

    readonly property Process fetchRunner: Process {
        stdout: StdioCollector {
            id: weatherStdout
            waitForEnd: true
        }
        stderr: StdioCollector {
            id: weatherStderr
            waitForEnd: true
        }
        onExited: exitCode => rootWeatherService.applyOutput(weatherStdout.text, weatherStderr.text, exitCode)
    }

    readonly property Timer refreshTimer: Timer {
        interval: rootWeatherService.refreshMs
        repeat: true
        running: rootWeatherService.enabled
        triggeredOnStart: true
        onTriggered: rootWeatherService.refresh()
    }

    readonly property IpcHandler ipc: IpcHandler {
        target: "qreep-weather"

        function refresh(): string {
            rootWeatherService.refresh();
            return rootWeatherService.enabled ? "refreshing" : "disabled";
        }

        function state(): string {
            return JSON.stringify({
                enabled: rootWeatherService.enabled,
                snapshot: rootWeatherService.snapshot,
                error: rootWeatherService.lastError,
                path: rootWeatherService.snapshotPath
            });
        }
    }
}
