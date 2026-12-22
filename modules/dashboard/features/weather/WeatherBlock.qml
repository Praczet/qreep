import QtQuick
import Quickshell

// The dashboard's weather block: WeatherCard, fed by the shared core/WeatherService.qml.
// Every dashboard card holds every block type, so this one only works while visible.
Item {
    id: rootWeatherBlock

    required property QtObject theme
    property var config: ({})
    property QtObject source: null
    property date now: new Date()

    readonly property bool apiEnabled: config.apiEnabled !== false

    implicitHeight: card.implicitHeight

    Component.onCompleted: {
        if (visible && source && apiEnabled)
            source.refreshIfStale();
    }

    // The sun moves; once a minute is enough to see it.
    Timer {
        interval: 60000
        repeat: true
        running: rootWeatherBlock.visible
        triggeredOnStart: true
        onTriggered: rootWeatherBlock.now = new Date()
    }

    WeatherCard {
        id: card

        width: parent.width
        wt: rootWeatherBlock.theme.modules.weather
        payload: rootWeatherBlock.apiEnabled && rootWeatherBlock.source ? rootWeatherBlock.source.payload : null
        error: !rootWeatherBlock.apiEnabled ? "Weather is switched off for this block." : rootWeatherBlock.source ? rootWeatherBlock.source.lastError : ""
        location: typeof rootWeatherBlock.config.location === "string" ? rootWeatherBlock.config.location : ""
        latitude: rootWeatherBlock.source ? rootWeatherBlock.source.latitude : 49.61
        longitude: rootWeatherBlock.source ? rootWeatherBlock.source.longitude : 6.13
        now: rootWeatherBlock.now
        showHours: rootWeatherBlock.config.showHours !== false
        iconSource: name => Quickshell.iconPath(name, "weather-overcast-symbolic")
    }
}
