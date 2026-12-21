# Dashboard Weather

Dashboard weather block. It shows what the shared `core/WeatherService.qml`
last heard from Open-Meteo and fetches nothing itself. Every card holds every
block type, so when it did fetch, opening the dashboard asked Open-Meteo eleven
times. It was very sure about the rain.

Coordinates and time zone come from `weather.latitude`, `weather.longitude` and
`weather.timezone` in `~/.config/qreep/settings.json` (default Luxembourg).
`location` below is only the label on the card.

Use it from `modules/dashboard/configs/main_dashboard.json`:

```json
{
  "type": "weather",
  "showTitle": false,
  "config": {
    "apiEnabled": true,
    "location": "Luxembourg",
    "temperature": "37°C",
    "condition": "Overcast",
    "wind": "Wind 9 km/h",
    "icon": "weather-overcast-symbolic",
    "forecast": [
      { "day": "Sat, Jun 27", "low": 20, "high": 38, "icon": "weather-overcast-symbolic" }
    ]
  }
}
```

`temperature`, `condition`, `wind`, `icon`, and `forecast` are fallback values
shown before the first API response or when `apiEnabled` is `false`.

The block expects the dashboard card wrapper to handle placement, size,
background, border, and animation. This file only owns weather content.
