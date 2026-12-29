# City

What is going on in the city on the wallpaper, and why it looks like that. It
began with the question why Sector 84 was green. A chlorine leak, 95%, gone at
midnight. That is now the first thing you see, and not line 14 of a terminal dump.

```bash
quickshell -c qreep ipc call qreep-city toggle    # also in KIP: City status
```

| IPC | Does |
| --- | --- |
| `toggle`, `showMe`, `hideMe` | open and close |
| `refresh` | ask wildpaper again; does nothing while it is closed |
| `toggleMode` | full-screen page or normal window, remembered as `city.mode` |
| `toggleLook` | cards or old green screens, remembered as `city.look` (`cards`, `crt`) |

| Key | Does |
| --- | --- |
| Ctrl+R | ask again |
| Ctrl+T | cards, or old green screens: everything on the page at once (pulls the plug of the AI) |
| Ctrl+K | the terminal, and back |
| Ctrl+D | the drawers, and back |
| Ctrl+N | the numbers, and back |
| Ctrl+Enter | page or window |
| Esc | close; so does a click beside the cards |

## What it shows

* **The reason, on top.** The first of these that is true: an alert, a police
  chase, a hack or another event, a pollutant above a third, the weather. A burst
  that somebody fired is told by its pollutant; once the rain has washed it out,
  it explains nothing and is skipped.
* **The air.** A layer of haze for each pollutant, in its own colour, as high as
  there is of it. Clean air is an empty card.
* **Today.** The hours, what goes on now (lit), what is still to come. The next
  thing after today is one quiet line. A chase that is still to come says "if the
  weather allows": a storm calls it off. At the foot is what every sign says
  now, whose it is, and its small print. Signs with only a name on
  them are skipped, and so is a letterhead (`letterheads` in `CityText.qml`;
  `speakers` there says whose sign is whose).
* **The sky there.** The weather there and here, the moon, the season, the share
  of neon and homes with the light on, and what is switched off. By day a lit home
  is somebody who skips work; the lit floors on the picture are offices.
* **The screens.** Four, two by two. The
  fourth watches THE ONE, Mr OnOne, with a heat camera: at home, at work or missing
  (only that name goes on the page). One with nothing to show has no signal. The third is a wanted list: who is at home in working hours, by name and address. The
  second counts who is out at work, or by night the homes with the light on; its two
  buildings have as many windows lit as the city has. The first is GovTube's billboard, redrawn from the scene: the name
  down the side, the winged globe, the news typed out, the box. It smiles during
  Mandatory Happiness. Hacked, it is pink, says TRUTH and has the flower of The
  Unclaimed. When GovTube is dark, so is
  the tube. A scene without screens has no such card.

**Starting up**, every screen boots under the sign of PraczetIndustry (`CityBoot.qml`,
`CityLogo.qml`; the words are `boot` in `clerk.json`). It takes two seconds the first time
and one when an earlier answer is there. Then the screens come on one after another. The
machine only pretends, except for its last line: `NO ANSWER` stays until wildpaper answers.

**The terminal** (`Ctrl+K`) is where the clerk of PraczetIndustry sits. `help` lists the
commands, `help alert` explains one in plain words, and anything else goes to wildpaper as
a list of arguments, never through a shell. Its commands and their values come from
`wildpaper help --json`, so a new command there is a new word here. What only looks, runs;
what ends by itself, runs and is signed `clerk 84`, which the page then shows; what lasts
asks `Y/N` first. Tab goes on with a word, `↑` brings an earlier line back (not kept after
the page closes), `Ctrl+C` stops what runs. It is glass or an old screen, as the page is. `ls` and other words from a real
shell only get an answer (`shell` in `clerk.json`), except `cd incidents`, `man alert` and
`history`, which do what they say (the history is the approved version: `history` in
`clerk.json` has the lines that nobody typed; the arrow keys know the real one). The clerk's words are in `clerk.json`; what
wildpaper answers is shown as it is.

**The drawers** (`Ctrl+D`, or `drawers` in the terminal) show that no accident is one.
INCIDENTS has the next fourteen days from `wildpaper events --planned --json`, a folder per
day, and "Let it happen now" starts one at once, as long as planned and signed `clerk 84`.
It never starts by accident: Enter opens the file, and a second Enter does it. RESIDENTS has
the people with a name, those who skip work stamped TRUANT, and then every building with its
floors, from `wildpaper tenants --json`. Mr OnOne has a file of his own: whoever lives at
`appnumber` in the status gets the eye, his state from CH 4, and another note every minute. TRUTH has every text
the signs can show, by who says it, from `wildpaper slogans --json`; "Say it now" puts one
on the signs for 20 minutes, as a hack signed `clerk 84`. The Unclaimed have no signs, so
theirs goes over GovTube. The texts of the
private speeches (`private`) are shown a passage at a time, with no button, and belong in no
test, log or screenshot. In `clerk.json` a line of a form can have several values that take
turns, and `about` gives one text its own, by its first line. The button in a person's file has the big
billboard talk about them for five minutes (`wildpaper inspect`), if their window can be seen;
Mr OnOne's only while he is at home. A building is asked about when it is opened. The
arrows walk, `Ctrl+R` reads again.

**Refinement** (`Ctrl+N`, or `refine` in the terminal) is the clerk's work: digits that are
afraid of the mouse. Most are calm; a few groups tremble when it comes near, and a click (or the
arrows and Enter) puts them into a bin. Twelve make a file. A file has the name of a real
building, but the end says nothing of what it was for. "Take the reward" writes
`~/.cache/qreep/city/b04.json` and runs `wildpaper light --file` with it: every window of that
building in the colour of who lives there, and its edges in that of the most. When the light is
on, and only then, there is a report: how many homes are fanatic (gold), loyal (warm white),
obedient (green), doubtful (blue) or rebel (red). That is made up, and another test of the same
building finds others; only Mr OnOne is always a rebel. A wildpaper without `light` gives the
whole city one light (`ambience 5m`). The next report of that building replaces the file: copy
it to keep or change it. Files are of buildings that can be seen; `refine 4` in the terminal
opens the file of building 4. How far a file is, is not saved.

**Between two views** (`Ctrl+T`, `Ctrl+K`, `Ctrl+D`, `Ctrl+N`, the AI coming or going, its plug) there is static for
a second, as if somebody changed the channel. The view changes behind it.

**When the AI is mayor** (`ai-takeover`, until its all clear) the page is its own:
everything on old screens in its colour, eyes that follow the mouse, a wall of windows
behind it all that it writes on, and lies on every card. One card changes its lie every
few seconds, and now and then all screens are one large eye. A hacked GovTube is the one
screen it does not get. Only the line under the heading stays true: what this is, and
until when. `Ctrl+T` pulls the plug: the real page for 10 seconds.

The lies are in `lies.json`; an edit shows at once. `in` is minutes from now, `now` is
lit, `grows` is percent per 2 seconds. A file that cannot be read is not used, and the
shell log says why. To see it all: `wildpaper alert ai-takeover 5m`, which takes over
the wallpaper too.

A part the scene does not have is left out. On a quiet hill (`starter`) that
leaves one card, which is about right for a hill.

## Where it comes from

`wildpaper status --json`, run only by `CityService.qml`: when the page opens, on
`Ctrl+R`, and once a minute while it is open. Nothing runs while it is closed. The
last answer stays while a new one loads, so right after `wildpaper switch` you may
see the old scene for a second.

When it goes wrong, the last good answer stays, and the footer gives the error and
how old the answer is. Without `wildpaper` it names the wrapper that is missing,
`~/.local/bin/wildpaper`.

## The files

| File | Job |
| --- | --- |
| `City.qml` | controller: IPC, page or window |
| `CityService.qml` | runs `wildpaper`, keeps the last answer and the error |
| `CityText.qml` | every word and every choice (which reason, what is today); no Quickshell, tested in `tests/tst_city_text.qml` |
| `CityBody.qml` | the page without a frame |
| `CityAir.qml`, `CityToday.qml`, `CitySky.qml` | three of the cards; `CityEvent.qml` is a line of the middle one and `CitySign.qml` one of its signs |
| `CityCard.qml` | the frame of every card, and of every screen when `ct.crt` |
| `CityWall.qml`, `CityEye.qml` | the AI's wall of windows, and its eye |
| `CityUnclaimed.qml` | the flower of The Unclaimed |
| `CityStats.qml` | the statistics on the second screen |
| `CityWanted.qml` | the wanted list on the third |
| `CityWatched.qml`, `CityCorners.qml` | the camera on Mr OnOne on the fourth |
| `CityConsole.qml` | the terminal; `CityConsoleText.qml` its grammar (tested), `CityDesk.qml` runs wildpaper, `clerk.json` the words |
| `CityDrawers.qml` | the drawers; `CityDrawersText.qml` what is in them (tested), `CityReader.qml` asks wildpaper |
| `CityRefinement.qml` | the numbers on the wall; `CityNumbers.qml` which of them are afraid, and who is loyal (tested); `CityLoyalty.qml` the report |
| `CityStatic.qml`, `static.png` | the static between two views |
| `CityScreens.qml` | the four screens; `CityTube.qml` is one: put what it shows inside and set `live` |
| `CityBillboard.qml` | GovTube on a tube; its measures and paths are those of `screen-wall-1` in wildpaper's `sector-84.svg` |
| `CityPanel.qml`, `CityWindow.qml` | the two frames |
| `CityTheme.qml` | sizes and colours; only pollutants and alerts bring their own, and the green of the old screens |

## What it does not do

It changes nothing in the city: `wildpaper calm`, `banners` and `roof-ad` stay in
the terminal for now. No history and no forecast of the air: the JSON has no such
numbers.
