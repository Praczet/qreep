# Dashboard Module

Qreep dashboard is a top-level shell surface, not a bar-owned popup.

This is the dashboard engine and the main dashboard instance. Aegis also uses
this renderer, but it has its own IPC target and config. Do not make the main
dashboard carry Aegis blocks just because the renderer can.

It started as a fake canvas to prove sizing, placement and the entry
animation. It now has real blocks, and the main dashboard is for life, not the
system: today, health, learning, reading, people. CPU, disks, Borg and updates
belong in Aegis.

## IPC

```bash
quickshell ipc call qreep-dashboard toggle
quickshell ipc call qreep-dashboard showMe
quickshell ipc call qreep-dashboard hideMe
quickshell ipc call qreep-dashboard refresh
```

## Config

The draft config lives at:

```text
modules/dashboard/configs/main_dashboard.json
```

This is repo-local for now so it can be reviewed with the module. User config can
move to `~/.config/quickshell/qreep/dashboard.json` once the schema is less
likely to change every time someone looks at it funny.

Aegis uses the same schema from:

```text
modules/dashboard/configs/aegis_dashboard.json
```

## Blocks

Current real blocks:

- `clock` / `digital-clock`: local clock displays.
- `weather`, `image`, `word-of-the-day`: see their READMEs under `features/`.
  `image` loads its `path` only while it is the visible block.
- `aegis*`: system overview blocks backed by the Aegis service.
- `bloom`: last Unclaimed Bloom wallpaper/profile/palette card.
- `borg`: last Borg backup card. It watches `~/.cache/qreep/borg/state.json`
  and falls back to `~/.cache/qreep/borg/final.json` for archive metadata.
- `hablo`: Q-Hablo streak, today's answers, a small activity grid, and the
  reminder word Mox would bring up. It watches `~/.cache/qreep/hablo/state.json`
  and nothing else. Config: `weeks` (16), `cellSize` (16).

Life blocks (main dashboard only):

| Type | Reads | Config (default) |
| --- | --- | --- |
| `today` | the bar clock's calendar files, through its own `EventStore` with `ipcEnabled: false`; `~/.config/qreep/schedule.json` and `~/.cache/qreep/schedule/*.json` | `personalLimit` (2), `tomorrowLimit` (3), `showSchedule` (true), `indent` (14), `showWeek` (true), `weekDots` (4) |
| `potato-fast` | `potato-fast --json` through the bar's `PotatoFastService` (`ipcEnabled: false`); dates and `fastHours` from `~/.cache/potato/health.json` | `history` (14 fasts) |
| `books` | Logseq pages with `type:: book`, through `tools/platen/book shelf --no-notes`, in the graph Platen uses | `nextLimit` (3), `finishedLimit` (3), `years` (3), `showStats` (true) |
| `birthdays` | the ``## Name `YYYY-MM-DD` `` headings of a Markdown file, plus dated list items and deeper headings below them (shown as `Name ~Person`), same as `next-birthday.nvim`; year `xxxx`, or one that makes the person older than 120, means unknown and shows as `turns something` | `path` (`~/Notes/docs/me-social.md`), `days` (30), `limit` (6), `showAge` (true) |
| `commits` | `git log --branches --author=<that repo's user.name>` in every repo under `roots`, once per opening (about 0.7 s for ~3000 commits) | `roots` (`["~/Development"]`), `weeks` (26), `workPaths` (`["work/"]`), `topLimit` (3) |

Notes that save a trip into the QML:

- `today` shows a strip of today and the next six days (one dot per event, up
  to `weekDots`, then `+`), what is still ahead today, tomorrow's first events,
  the next personal (`AD…`) events, and each enabled Schedule task as
  `at 22:00`, `waiting for a yes`, `done 07:28` or `not run today`. It needs
  about 360 px of height; less cuts off the bottom sections first.
- `potato-fast` never reads the journal `note` field.
- `books` shows covers: the page's own `cover::`, or the one Platen's shelf fetched. It never
  fetches one itself; a book without a cover gets a cloth binding until you open that shelf. The
  line under the covers names the one under the mouse. The text of your notes never reaches the card.
  It reads `title`, `author`, `series`, `volume`, `status`
  (`in-progress`, `to-read`, `finished`), `medium`, `finished` and `history` (every time; the stats count them all). `medium`
  is `audio`, `ebook` (also `kindle`, `epub`) or `book` (also `paper`,
  `physical`, `print`, `paperback`, `hardcover`); anything else counts as
  other. Stats: a donut per recent year, this year's months, this month's
  finishing days (`BooksStats.qml`, which Platen's full-screen shelf shows too).
- `commits` counts only commits by each repo's own `user.name`, so forks
  such as superfile do not drown your work. A repo path under a `workPaths`
  prefix counts as work. The streak ends today, or yesterday if today has no
  commit yet. `Android/Sdk` and `node_modules` are skipped.
- `birthdays` shows only dated entries; other notes about each person stay
  off screen. Rows that do not fit above the timeline are left
  out; their dots stay on the line. Keep `days` short if the dashboard ever meets a screen
  share.

Every card holds every block type and shows one. A block that reads files or
runs commands must gate that on `visible`, or twelve hidden copies will do the
work. A block that reuses a service with an `IpcHandler` must turn its IPC off
(`ipcEnabled: false`), or the log fills with duplicate-target warnings.

Quickshell has refused inline `component Foo: ...` types that `qmllint`
accepted. Give reusable pieces their own files (`BooksCover.qml`,
`BirthdaysDateTile.qml`).

Blocks use explicit `width` and `height`. Preferred placement is anchored:

```json
{
  "anchorPoint": "middle-center",
  "dx": 0,
  "dy": 0
}
```

`anchorPoint` supports `top-left`, `top-center`, `top-right`, `middle-left`,
`middle-center`, `middle-right`, `bottom-left`, `bottom-center`, and
`bottom-right`. `dx` and `dy` offset from that anchor. Old `x`/`y` top-left
placement still works as fallback while the draft is learning to behave.

### Card Style

Every block is rendered inside a `DashboardCard`. Shared card chrome can be set
once with `cardStyle`, then overridden by any block that needs to be special.
Special blocks should justify themselves quietly.

```json
{
  "cardStyle": {
    "color": "{{on_surface}}",
    "backgroundColor": "{{surface}}",
    "borderColor": "{{outline}}",
    "radius": 18,
    "borderWidth": 1,
    "padding": 20
  },
  "blocks": [
    {
      "id": "plain-card",
      "type": "fake",
      "showBackground": true,
      "showBorder": true
    },
    {
      "id": "louder-card",
      "type": "fake",
      "color": "{{on_surface_variant}}",
      "backgroundColor": "{{surface_container}}",
      "borderColor": "{{primary}}",
      "radius": 10,
      "borderWidth": 2,
      "padding": 16
    }
  ]
}
```

Top-level block style options:

| Option | Type | Default | Notes |
| --- | --- | --- | --- |
| `showBackground` | boolean | `true` | Paints the outer card background. |
| `showBorder` | boolean | `true` | Paints the outer card border. |
| `color` | color string | `cardStyle.color`, then dashboard text color | Outer card title/body/meta text color. Feature blocks may still use their own colors. |
| `backgroundColor` | color string | `cardStyle.backgroundColor`, then dashboard theme surface | Outer card background. |
| `borderColor` | color string | `cardStyle.borderColor`, then dashboard theme border | Outer card border and title divider. |
| `radius` | number | `cardStyle.radius`, then dashboard theme radius | Outer card corner radius. |
| `borderWidth` | number | `cardStyle.borderWidth`, then dashboard theme border width | Outer card border width. |
| `padding` | number | `cardStyle.padding`, then dashboard theme padding | Inner content margin. |

Supported theme color tokens:

```text
{{background}}, {{surface}}, {{surface_variant}}, {{surface_container}},
{{surface_container_high}}, {{surface_container_highest}}, {{primary}},
{{primary_container}}, {{primary_fixed_dim}}, {{secondary}}, {{tertiary}},
{{on_background}}, {{on_surface}}, {{on_surface_variant}}, {{on_primary}},
{{on_primary_container}}, {{outline}}, {{outline_variant}}, {{error}},
{{warning}}, {{success}}
```

## Hyprland

Layer namespace:

```text
qreep-dashboard
```

Blur belongs in Hyprland layer rules. QML should control the overlay opacity and
card surfaces; Hyprland can do the blur without QML pretending to be a compositor
with hobbies.
