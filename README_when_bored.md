# Qreep

Qreep is Adam's Quickshell shell. It started as a Waybar-shaped experiment and
is now exactly the sort of thing that needs documentation before future Adam
starts guessing. Guessing is how tiny panels become archaeology.

This file is the map. The details live in each module's README, because a
detail copied into two places ages at two different speeds.

## Run

Qreep is installed by symlinking the repo into Quickshell's config directory:

```bash
ln -s ~/Development/Hyprland/quickshell/Qreep ~/.config/quickshell/qreep
quickshell -c qreep
```

Use this when relaunching during tests:

```bash
quickshell -c qreep --no-duplicate
```

That second command refuses to spawn another copy if one is already running.
Useful if you do not want a bar colony.

IPC examples below use the `qreep` command, which `scripts/install` puts in
`~/.local/bin`; `qreep list` shows every target and function. The long form is
`quickshell -c qreep ipc call qreep-<name> <function>`, and module READMEs often
spell it with `--path ~/Development/Hyprland/quickshell/Qreep`. All three reach the
same instance. Plain `quickshell ipc call ...` does not: it looks for a config
named `default`.

## Layout

```text
shell.qml        hosts the bar and every top-level module
core/            shared services (config, sound, system sensors, weather)
components/      reusable UI pieces
modules/         top-level modules, one folder each
modules/bar/features/   bar-owned pills, panels, services, and popups
theme/           public theme entry point and generated colours
scripts/         helper scripts, systemd units, Polkit policy, install
tools/           jarvis, kip, triagectl, and the helpers behind doctor, backup, resume, attention
fixtures/        q-hablo language packs
tests/           QML unit tests, run by scripts/check
docs/            module map, bar ownership map, design notes, q-hablo, QuestLog, archive
```

Reusable wrappers stay in `components/`. Theme entry points stay in `theme/`.
Old agent briefs live in [`docs/archive/`](docs/archive/README.md) and describe
plans, not the current code.

## Module index

Top-level modules, all hosted directly by `shell.qml`. Keybinds are the ones in
Adam's Hyprland `binds.lua`, not something Qreep sets.

| Module | What it is | IPC target | Keybind | Docs |
| --- | --- | --- | --- | --- |
| Aegis | system information overlay on the dashboard renderer | `qreep-aegis` | `SUPER+SHIFT+Escape` | [README](modules/aegis/README.md) |
| Awake | keeps the screen awake while somebody asks | `qreep-awake` | — | [README](modules/awake/README.md) |
| Backup | Borg backup page: age, four weeks, targets, restore | `qreep-backup` | — | [README](modules/backup/README.md) |
| Bloom | Unclaimed Bloom progress card | `qreep-bloom` | — | [README](modules/bloom/README.md) |
| City | why the city on the wallpaper looks as it does | `qreep-city` | — | [README](modules/city/README.md) |
| Clipboard | clipvault history as a deck of cards, with search and pins | `qreep-clipboard` | `SUPER+SHIFT+V` | [README](modules/clipboard/README.md) |
| Dashboard | main dashboard of JSON-configured blocks | `qreep-dashboard` | `SUPER+Escape` | [README](modules/dashboard/README.md) |
| Displays | monitors to scale, dragged into place, saved as profiles | `qreep-displays` | — | [README](modules/displays/README.md) |
| Doctor | what is wrong with the machine, silent otherwise | `qreep-doctor` | — | [README](modules/doctor/README.md) |
| Expose | map of all workspaces with real previews and search | `qreep-expose` | `SUPER+Tab` | [README](modules/expose/README.md) |
| bymyheart | Learn a text by heart while it fades, with a lector | `qreep-bymyheart` | - | [README](modules/bymyheart/README.md) |
| bymymind | A Markdown file as a mind map, steered by comments in it | `qreep-bymymind` | - | [README](modules/bymymind/README.md) |
| bymysoul | Diagrams written as text, in any Markdown file | `qreep-bymysoul` | - | [README](modules/bymysoul/README.md) |
| Qookbook | Your recipes on shelves, counted for more or fewer people, and the cooking as a diagram. Plan them for your week, and print the shopping list or take it on the phone. A link, a pasted text or what you remember becomes a new one | `qreep-qookbook` | - | [README](modules/qookbook/README.md) |
| Fast Password | Polkit-gated, allowlisted KeePass entry copier | `qreep-fast-password` | `SUPER+SHIFT+L` | [README](modules/fastpassword/README.md) |
| Focus | countdown that keeps popups quiet | `qreep-focus` | — | [README](modules/focus/README.md) |
| Hablo | Q-Hablo, the French game | `qreep-hablo` | — | [design and docs](docs/q-hablo.md) |
| KIP | launcher, slash commands, local-AI prompt | `qreep-kip` | `SUPER+Space`, `SUPER+/`, `SUPER+F1`, `SUPER+F2`, `SUPER+SHIFT+C` | [README](modules/kip/README.md) |
| Night light | remote for `hyprsunset` | `qreep-nightlight` | — | [README](modules/nightlight/README.md) |
| Notification | notification server, popups, centre | `qreep-notification` | `SUPER+N`, `SUPER+SHIFT+N` | [README](modules/notification/README.md) |
| Orbit | keyboard-first radial launcher drawn from JSON | `qreep-orbit` | `SUPER+CTRL+Space` | [README](modules/orbit/README.md) |
| OSD | on-screen messages, progress, volume, brightness | `osd` | — | [README](modules/osd/README.md) |
| Places | project pages plus folders, drives, shares, hosts | `qreep-places` | `SUPER+grave` | [README](modules/places/README.md) |
| Polkit | session auth agent, with a demo mode | `qreep-polkit` | — | [README](modules/polkit/README.md) |
| Prism | colour history, favourites, palettes, harmonies | `qreep-prism` | `SUPER+P` (pick), `SUPER+SHIFT+P` | [README](modules/prism/README.md) |
| QuestLog | quest journal over the Places projects | `qreep-questlog` | — | [README](modules/questlog/README.md) |
| QyUI | settings window: bar layout, pills, module settings | `qreep-qyui` | — | [README](modules/qyui/README.md) |
| Record | screen recording through `wf-recorder` | `qreep-record` | — | [README](modules/record/README.md) |
| Resume | "Where was I?", on request or after a break | `qreep-resume` | — | [README](modules/resume/README.md) |
| Schedule | timed changes with a gate for others | `qreep-schedule` | — | [README](modules/schedule/README.md) |
| Screenshot | delayed region screenshot panel | `qreep-screenshot` | `Ctrl+Print` | [README](modules/screenshot/README.md) |
| Sound | default output and input picker | `qreep-sound` | — | [README](modules/sound/README.md) |
| Timer | count-up and countdown panel | `qreep-timer` | `SUPER+Q` | [README](modules/timer/README.md) |
| Triage | Arch package triage, read-only against the system | `qreep-triage` | — | [README](modules/triage/README.md) |
| Wallpaper | wallpaper picker that hands off to `wallset` | `qreep-wallpaper` | `SUPER+T` | [README](modules/wallpaper/README.md) |

KIP finds most of these by name, which is why so few have a keybind.

Bar features under `modules/bar/features/`:

| Feature | What it is | IPC target | Docs |
| --- | --- | --- | --- |
| awake | shown while something keeps the screen awake | — | [module](modules/awake/README.md) |
| battery | UPower battery pill | — | [README](modules/bar/features/battery/README.md) |
| borg | Borg backup state, tooltip card, panel with progress | `qreep-borg` | [README](modules/bar/features/borg/README.md) |
| clock | clock, calendar page, calendar sync | `qreep-calendar`, `qreep-calendar-page` | [README](modules/bar/features/clock/README.md) |
| dnd | shown while do not disturb is on | — | [module](modules/notification/README.md) |
| language | keyboard layout pill | `qreep-language` | [README](modules/bar/features/language/README.md) |
| launcher | button that opens KIP | — | [README](modules/bar/features/launcher/README.md) |
| city | a skyline that opens the city page | — | [README](modules/bar/features/city/README.md) |
| monitorprofile | monitor layout icons; opens Displays | `qreep-monitor-profile` | [README](modules/bar/features/monitorprofile/README.md) |
| mpris | media pill, preview tooltip, player popup | `qreep-mpris` | [README](modules/bar/features/mpris/README.md) |
| network | wired, Wi-Fi, and Bluetooth pill, popup and window or page | `qreep-network` | [README](modules/bar/features/network/README.md) |
| nightlight | moon that warms with the screen | — | [module](modules/nightlight/README.md) |
| potatofast | POTATO fasting progress pill | `qreep-potato-fast` | [README](modules/bar/features/potatofast/README.md) |
| power | power panel, normal and fullscreen | `qreep-power` | [README](modules/bar/features/power/README.md) |
| record | red dot and time while recording | — | [module](modules/record/README.md) |
| thememode | light/dark switch through `spore mode` | `qreep-thememode` | [README](modules/bar/features/thememode/README.md) |
| timer | active timer pill | — | [README](modules/bar/features/timer/README.md) |
| tray | StatusNotifier system tray | — | [README](modules/bar/features/tray/README.md) |
| upchecker | update pill and panel, with Triage badges | `qreep-upchecker` | [README](modules/bar/features/upchecker/README.md) |
| vitals | runtime-toggleable CPU, temp, fan, battery, disk gauges | `qreep-vitals` | [README](modules/bar/features/vitals/README.md) |
| volume | volume pill with OSD feedback | — | [README](modules/bar/features/volume/README.md) |
| wayvibes | key and click sounds | `qreep-wayvibes` | [README](modules/bar/features/wayvibes/README.md) |
| workspaces | Hyprland workspaces and client popup | — | [README](modules/bar/features/workspaces/README.md) |

The `doctor`, `resume` and `questlog` pills live with their modules.

Some dashboard blocks have their own READMEs under `modules/dashboard/features/`
(clock, image, weather, wotd); the rest are in the dashboard README. The word-of-the-day pipeline is in
[`docs/mot-du-jour.md`](docs/mot-du-jour.md).

## Bar

The main bar is `modules/bar/Bar.qml`.

It owns:

- the left, center, right, and overlay slots;
- shared services used by bar modules;
- shared tooltip surfaces;
- feature panels/popups that are opened from bar buttons.

The detailed ownership map lives in
[`docs/bar-ownership-map.md`](docs/bar-ownership-map.md). Read that before
moving feature surfaces around. It is cheaper than guessing, which remains a
popular but poorly reviewed debugging strategy.

Bar mode and screen:

```bash
qreep bar getMode
qreep bar setMode reserved    # or overlay, collapsed
qreep bar toggleCollapsed
qreep bar moveToFocused       # bar follows you on request, not on every focus change
qreep bar getScreen
```

Settings live in `~/.config/qreep/settings.json`, which holds only what differs
from the defaults. It is watched, so hand edits apply at once. Delete a key to get
the default back. If the file stops being valid JSON, Qreep warns, keeps the last
good values and refuses to overwrite it until you fix the typo.

```json
{
    "bar": {
        "mode": "overlay",
        "hiddenPills": ["potato-fast"],
        "pinnedPills": ["clock"],
        "vitals": { "indicators": ["cpu-temp", "disk"] }
    }
}
```

`bar.mode` is the mode the bar starts in; QyUI or a hand edit sets it.
`qreep-bar setMode` and friends stay temporary, so a keybind collapsing the bar for a game does not decide the next
boot. Pill and Vitals IPC changes are saved.

Workspace and calendar settings live under `bar.workspaces`, `bar.calendar` and
`bar.clock`. The keys are listed in `modules/qyui/QyuiCatalog.qml`, and QyUI shows
them with their limits. A wrong type falls back to the default, and a number out of
range goes to the nearest limit.

`bar.slots` decides where things sit. Any slot can be left out, and an item you
forget returns to the end of its default slot instead of vanishing:

```json
{ "bar": { "slots": { "left": ["launcher", "workspaces", "clock"] } } }
```

```bash
qreep bar-layout listSlots
qreep bar-layout movePill clock left 2   # slot, 0-based position
qreep bar-layout resetLayout
```

Pill state uses two separate ideas:

```bash
qreep bar-pill enablePill clock    # add pill to the bar
qreep bar-pill disablePill clock   # remove pill from the bar
qreep bar-pill expandPill clock    # full-size in collapsed mode
qreep bar-pill collapsePill clock  # collapsed strip in collapsed mode
qreep bar-pill listPills           # list known pill state
```

So in collapsed mode, `enablePill` makes the pill present, and `expandPill`
makes it full-size. Separate switches. Fewer surprise side effects, which is a
lifestyle choice.

Current known runtime pills are `clock`, `workspaces`, `mpris`, `timer`, `record`,
`awake`, `dnd`, `doctor`, `resume`, `questlog`, `upchecker`, `monitorprofile`, `nightlight`,
`thememode`, `borg`, `potato-fast`, `vitals`, `battery`, `network`, `language`,
`wayvibes`, `volume`, and `tray`. Unknown pill IDs return
an error instead of inventing state for `banana`, which is growth.

## Hyprland layer rules

Every surface has its own namespace, so every surface can get its own rule.
The bar is not the power panel. This is a useful fact, despite everything
trying to make it annoying.

`ignore_alpha` tells Hyprland not to blur behind pixels at or below that alpha.
It is how a full-screen layer gets blur only where it should:

- `0.1` blurs everything that is not fully transparent. KIP depends on this:
  its faint full-screen backdrop (alpha 0.18) sits just above it on purpose, so
  the whole desktop behind KIP blurs while the card stays sharp.
- `0.5` sits between a dimmed backdrop (about 0.32) and a card (about 0.75), so
  the backdrop dims without blurring and only the card blurs. Every
  `qreep-blurred-*` layer uses this.

What Adam's config currently does:

| Namespace | Blur | `ignore_alpha` | Notes |
| --- | --- | --- | --- |
| `qreep-bar` | no | — | do not blur this; transparent edges get halos |
| `qreep-blurred-power` | yes (shared `qreep-blurred-.*` rule) | 0.5 | power sidebar; the full-screen page `qreep-power` blurs itself |
| `qreep-popup-workspace-clients` | yes | 0.5 | |
| `qreep-blurred-upchecker` | yes (shared `qreep-blurred-.*` rule) | 0.5 | update card |
| `qreep-popup-osd` | yes | 0.1 | `blur_popups` |
| `qreep-kip` | yes | 0.1 | backdrop above the threshold on purpose |
| `qreep-orbit` | yes | 0.1 | |
| `qreep-aegis`, `qreep-dashboard`, `qreep-expose` | yes | 0.1 | |
| `qreep-triage`, `qreep-qyui`, `qreep-hablo`, `qreep-power`, `qreep-calendar`, `qreep-doctor`, `qreep-backup`, `qreep-questlog-journal`, `qreep-timer-page`, `qreep-books`, `qreep-city`, `qreep-fast-password-page` | no | — | full-screen pages; they blur the wallpaper themselves |
| `qreep-notification`, `qreep-notification-center` | yes | 0.1 | surfaces are input-masked too |
| `qreep-polkit` | yes | 0.1 | |
| `qreep-blurred-*` | yes | 0.5 | one regex rule; today bloom, clipboard, power, record, resume, screenshot, sound, upchecker |

New blurred panels: name the layer `qreep-blurred-<name>` and keep the card
above 50% opacity, the rest at most ~40%. The one rule covers them:

```lua
hl.layer_rule({
    name = "layerrule-qreep-blurred",
    match = { namespace = "qreep-blurred-.*" },
    blur = true,
    ignore_alpha = 0.5,
})
```

Rule shape, in the Lua config syntax:

```lua
hl.layer_rule({
    name = "qreep-kip",
    match = { namespace = "qreep-kip" },
    blur = true,
    ignore_alpha = 0.1,
})
```

## Hyprland window rules

Not everything is a layer. Prism, Wallpaper, Displays and the Wi-Fi manager are
`FloatingWindow`s, and so are Places, QyUI, Q-Hablo, Triage and City in window mode (`Ctrl+Enter`):
normal Hyprland windows you can move, resize, and send to another workspace.
Hyprland tiles them by default, which is a choice it makes without asking.

To open them floating and centred, at the size Qreep asks for, add a window
rule to `~/.config/hypr/modules/windows.lua` (Adam's config; anything Hyprland
loads works). The match is the window title, which each panel sets:

| Title | Module |
| --- | --- |
| `Qreep Displays` | Displays |
| `Qreep Hablo` | Q-Hablo, in window mode |
| `Qreep Places` | Places, in window mode |
| `Qreep Prism` | Prism |
| `Qreep QyUI` | QyUI, in window mode |
| `Qreep Wallpaper` | Wallpaper |
| `Qreep Triage` | Triage, in window mode |
| `Qreep City` | City status, in window mode |
| `Qreep Books` | the book shelf, in window mode |
| `Qreep Wi-Fi` | Network: cable, Wi-Fi and Bluetooth, opened from the network popup |

```lua
hl.window_rule({
    name = "windowrule-qreep-floating",
    match = { title = "^Qreep (Prism|Places|Wallpaper|QyUI|Triage|City|Wi-Fi|Displays|Hablo)$" },
    float = true,
    center = true,
})
```

Then reload and check Hyprland agrees:

```bash
# Reload the Hyprland config and print any config errors (empty is good).
hyprctl reload && hyprctl configerrors

# Open Prism, then list Qreep windows with their floating state and geometry.
quickshell -c qreep ipc call qreep-prism showMe
hyprctl clients -j | jq '.[] | select(.title | startswith("Qreep")) | {title, floating, size, at}'
```

`center` centres on the usable area, so the bar's reserved space pushes the
window down a little. That is arithmetic, not a bug.

Layer rules for `qreep-clipboard`, `qreep-popup-upchecker`, `qreep-popup-power` and `qreep-questlog` match nothing now
and can be deleted.

## Theme

The public theme object is `theme/QreepTheme.qml`. Colours come from
`theme/colors/UnclaimedBloomColors.qml`, generated by Unclaimed Bloom from
`theme/colors/template.qml`. Do not hand-edit the generated file; the next
wallpaper change will undo you without asking.

The repo holds one committed palette so a fresh clone starts. On a machine where the
theme rewrites it, keep it out of `git status` (once per clone):

```bash
git update-index --skip-worktree theme/colors/UnclaimedBloomColors.qml
```

Undo with `--no-skip-worktree`, for example when a pull complains about that file.

Module theme files live with their owning module and are aggregated by
`modules/ModulesTheme.qml`:

```text
modules/<module>/<Module>Theme.qml            one per top-level module
modules/bar/BarTheme.qml                      bar, plus BarPillTheme and TooltipTheme
modules/bar/features/<feature>/*Theme.qml     one per bar feature that needs tokens
modules/dashboard/features/aegis/AegisTheme.qml   Aegis lives here, not in modules/aegis/
```

`QreepTheme.qml` exposes global semantic colours and the aggregated module
theme:

```qml
readonly property QtObject modules: Modules.ModulesTheme {
    qreep: rootQreepTheme
}
```

Old paths such as `theme.module`, `theme.tooltip`, and `theme.dashboard` remain
as compatibility aliases for now. New module-specific code should prefer paths
like `theme.modules.aegis`, `theme.modules.bar.pill`,
`theme.modules.bar.tooltip`, `theme.modules.dashboard`, and
`theme.modules.notification`.

If a feature needs sizes, spacing, timing, or command names, put them in that
feature's theme file. Hardcoding in the button is how the next tweak becomes a
search warrant.

## Install

```bash
scripts/install
```

Copies the versioned helper scripts to stable names in `~/.local/bin`:

```text
qreep
qreep-attention
qreep-bloom-notify
qreep-calendar-sync
qreep-calendar-google-sync
qreep-calendar-microsoft-ics-sync
qreep-calendar-microsoft-sync
qreep-calendar-pull
qreep-notification-test-batch
qreep-region-screenshot-delay
```

and the zsh completion for `qreep` to `~/.config/zsh/completions/_qreep`.

It also builds and installs `triagectl` with cargo (skipped with a message if
cargo is missing), and installs the calendar user units:

```text
~/.config/systemd/user/qreep-calendar-sync.service
~/.config/systemd/user/qreep-calendar-sync.timer
```

Enable the timer only when wanted:

```bash
systemctl --user enable --now qreep-calendar-sync.timer
```

Not installed by `scripts/install`, on purpose or out of laziness:

- the `qreep-pass-*` helpers and the Polkit policy; see
  [`modules/fastpassword/README.md`](modules/fastpassword/README.md), because
  installing a policy needs root and deserves a deliberate moment;
- `jarvis` and its prompts; see [`tools/jarvis/README.md`](tools/jarvis/README.md);
- `kip`; see [`tools/kip/README.md`](tools/kip/README.md);
- the `q-hablo-*` scripts; see [`docs/q-hablo.md`](docs/q-hablo.md);
- `wallpaper-thumbs`, which runs from the repo next to its QML.

## Validation

```bash
scripts/check
```

It takes about 12 seconds and is read-only: QML syntax and imports, script syntax, the
tests in `tests/` and `tools/`, and whether the running shell loaded the last save and
answers on every IPC target. For one file by hand, use Qt 6's linter; the `qmllint` on
`PATH` may be the Qt 5 one, which fails on modern QML without saying why:

```bash
/usr/lib/qt6/bin/qmllint modules/bar/Bar.qml
```

Runtime smoke test:

```bash
quickshell -c qreep --no-duplicate
```

If it says an instance is already running, that is not a failed launch. It is the
command doing what the flag says. Suspiciously rare behavior.
