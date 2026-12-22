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
    "showHours": true
  }
}
```

On the main dashboard it fills the middle column under the clock (430 to 1080).
Word of the day left that spot on 2026-12-22: Hablo already brings a French word.
The block type still exists, one entry in `main_dashboard.json` away.

`showHours: false` drops the next-24-hours line when the card is too tall for its
spot. The old fallback values (`temperature`, `forecast`, ...) are gone: before the
first answer the card says so, instead of showing a made-up June.

## The card

`WeatherCard.qml` is one card for two places: this block and the calendar page
(`modules/bar/features/clock/CalendarPage.qml`, where the chosen day is marked in
the week). From the top:

* the sky behind the temperature: the horizon all the way round (north at both
  ends, E S W between), the sun and the moon where they are now, the moon in its
  phase, the sun's path through today dotted and dimmer behind clouds, sunrise and
  sunset written under the horizon where they happen. The strip is scaled to
  today's highest sun, so the short winter arc still fills it;
* condition, "feels like", and the wind in words, with where it comes from;
* the moon through its month: fifteen moons two days apart, faint, with today's
  in the middle drawn in full and named;
* the next 24 hours: temperature as a line, rain chance as bars, each night a dark band (☾) that fades out at dawn;
* the week: low to high as bars on one shared scale, the rain chance when it is
  30% or more, a dot for now on today;
* how long the day is, and how that changes tomorrow.

Positions come from `WeatherSky.qml`, the low-precision formulas from suncalc,
computed locally. Tested in `tests/tst_weather_sky.qml`. Nothing in the card has
Quickshell imports; icons come in through `iconSource`. Tokens: `WeatherTheme.qml`,
`theme.modules.weather`.

`core/WeatherService.qml` asks Open-Meteo for the extra fields (apparent
temperature, hourly temperature / rain chance / day, daily rain chance, sunrise,
sunset) in its one request. The snapshot file for Mox did not change.

The block expects the dashboard card wrapper to handle placement, size,
background, border, and animation. This file only owns weather content.
