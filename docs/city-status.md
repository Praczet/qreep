# Task: City status

Status: step 1 (wildpaper) is done, step 2 (Qreep) is built. Written 2026-12-29.
What is true today is in [modules/city/README.md](../modules/city/README.md).

A pretty display of `wildpaper status`, built like Triage and looking like the calendar page: what is going on in the city on the wallpaper, and why
it looks like that. It began with Adam asking why Sector 84 was green. The answer (a chlorine leak, 95%, gone at
midnight) was buried in a terminal dump. It should be the first thing you see.

Read first: `AGENTS.md`, `modules/triage/README.md`, `modules/bar/features/clock/CalendarPage.qml`, and in `~/Development/python/wildpaper` the files
`docs/events.md` and `scenes/sector-84/README.md`.

## Step 1, in wildpaper: `status --json`

```bash
wildpaper status --json
```

It answers for the scene on the desktop, in about a second. This is the morning it was written:

```json
{
  "ok": true,
  "at": "2026-12-29T09:03:55+01:00",
  "scene": {"id": "sector-84/sector-84", "name": "Sector 84"},
  "planet": {"season": "Thaw", "through": 0.971},
  "moon": {"name": "Kael", "lit": 0.788, "waxing": true},
  "weather": {
    "here": {"condition": "overcast", "temperature": 6.2},
    "there": {"condition": "overcast", "temperature": 24.2},
    "wind": 13.0
  },
  "air": [
    {"name": "chlorine leak", "chemical": "Cl2", "amount": 0.946, "color": "#2cff25", "day": 1, "days": 1,
     "until": "2026-12-30T00:00:00+01:00", "burst": false, "source": null, "why": ["thick in still air"]},
    {"name": "smog", "chemical": "NO2", "amount": 0.266, "color": "#d99e47", "day": 3, "days": 4,
     "until": "2026-12-31T00:00:00+01:00", "burst": false, "source": null, "why": ["thick in still air"]}
  ],
  "neon": {"on": 1091, "of": 1550},
  "windows": {"lit": 0, "of": 16052},
  "police": {"now": false, "until": null, "next": "2026-12-29T13:22:00+01:00"},
  "alert": {"now": null, "next": {"name": "solar-flare", "color": "#b48cff", "at": "2027-01-07T20:36:00+01:00"}},
  "events": [],
  "switches": {"banners": false, "roof-ad": false}
}
```

- A part the scene does not have is `null`, `weather` too when there is none. The page leaves it out.
- An alert that is on has `name`, `color`, `clearing` (its all clear), `says` (the words on the signs) and `until`.
- A `burst` in the air was fired by somebody (`source`); its `day` and `days` are `null`.
- `events` has the same entries as `wildpaper events --json`, which Mox reads. A police chase that came by itself is only in `police`.
- `windows` counts homes, so by day it is about 0. The lit floors you see then are offices.
- No coordinates. That is on purpose.
- `mr-noone` is a resident the city watches: at `home`, at `work` or `missing`. `appnumber` is his flat.
- An error is `{"ok": false, "error": "..."}` with exit 2.

## Step 2, in Qreep: `modules/city/`

Same bones as Triage, and copy its habits rather than inventing new ones:

| File | Job |
| --- | --- |
| `City.qml` | controller: IPC target `qreep-city` (`toggle`, `showMe`, `hideMe`, `refresh`, `toggleMode`), lazy loaders, page or window (`city.mode`) |
| `CityService.qml` | the only one that runs `wildpaper`; keeps the last good answer and the error |
| `CityBody.qml` | everything shown, without a frame |
| `CityPanel.qml` | full-screen page: blurred wallpaper, scrim, `QreepEntrance`; layer `qreep-city` |
| `CityWindow.qml` | the same body in a normal window (`Ctrl+Enter`) |
| `CityTheme.qml` | sizes and colours, registered in the theme like Triage's |
| `README.md` | what it is, IPC, what it does not do |

Host it in `shell.qml` like Triage. No bar button unless Adam asks; it opens from IPC, so Orbit and KIP can have it.

`status` reads the whole scene each time. Run it when the page opens, on `Ctrl+R`, and once a minute
while it is open (the picture changes no faster). Never while it is closed. Show the last answer while a new one loads.

## How it should look

The calendar page (`docs/assets/screenshots/qreep-calendar.png`) is the model: one line on top, three cards, and nothing else.
Triage, QuestLog and the book shelf are the same family. Adam named all of them.

1. **On top, the reason the city looks as it does**, big and thin like "Wednesday 23 December": "Chlorine leak". Under it, small, in
   the accent: "95% · thick in still air · until midnight". The first of these that is true: an alert, a police chase, a
   hack or other event, a pollutant above a third, the weather.
2. **Left card, the air.** Each pollutant is a layer of haze in its own `color`, its height its `amount`, its upper edge a slow
   wave. Name and percent sit on the layer. Clean air is an empty, calm card.
3. **Middle card, today in the city.** Like the day card: the line of hours with a mark for now, then the list. "13:22 Police
   chase, in 4 h 19 min". What goes on now is lit, as `CalendarDayEvent` does it. An alert next week is one quiet line below, like
   the calendar's upcoming events.
4. **Right card, the sky there.** Like the weather card: a big "24°" with "6° here" beside it, the condition and the wind, the moon Kael in its
   phase (`WeatherMoon.qml` takes `fraction` and `waxing`, and has no Quickshell imports), and the season as a bar
   with a dot: "Thaw, nearly over". At its foot neon and homes lit, and what is switched off.

Reuse `WeatherMoon.qml`. `QuestLogWave.qml` shows how the wave is drawn, but it takes a quest: borrow the curve, not the file. `WeatherSky.qml` computes the Earth's sun and moon, so it is wrong for a
planet with its own. `CalendarDay` belongs to the calendar's events: copy its look, do not bend it to take a city.

Pollutants and alerts bring their own colours, and those are the only ones from outside the theme. Everything else uses theme tokens.

## Not in v1

- No buttons that change the city. `calm`, `banners` and `roof-ad` are a good v2, once looking at it is a pleasure.
- No list of trees, picks, drawings or palette codes. The terminal has them.
- No history, and no forecast of the air through the day. The weather card's 24-hour line would suit it, but the JSON has no such numbers yet.

## Errors, said properly

- `wildpaper` not found: say so, and that it is a small wrapper in `~/.local/bin/wildpaper`.
- It fails or answers something that is not JSON: keep the last answer, say how old it is and show the last line of its error.
- The scene has no city (`starter`, `trial`): show the parts it has. An almost empty page is right for a quiet hill.

## Done means

- `quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-city toggle` opens and closes it, and `Escape` closes it.
- It names the reason for a leak, an alert and a police chase. For the last: `wildpaper trigger police-chase 3m`.
- It shows the scene on the desktop, also right after `wildpaper switch city`.
- Nothing runs while it is closed.
- `scripts/check` passes, `uv run pytest` passes in wildpaper, and `docs/module-map.md` has an entry.

## Open question

The name. `City status` is boring on purpose, as folders should be. The page itself could call itself **Town Hall**, since that is
who would publish these figures, and adjust them.
