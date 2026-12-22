# Power Feature

## What It Does

Shows the power button in the right bar slot. Clicking opens the sidebar: a
card hanging from the bar at the right edge (it drops out of the bar, on
whichever edge the bar sits) with a row per action, each saying in one line what it
does, and a soft highlight that glides to the chosen row.
`qreep-power toggleFullscreen` (Ctrl+Alt+Del) opens the full-screen page in the
journal's family: the wallpaper blurred, the time and uptime in big light type,
and a card per action.

Actions you cannot take back (everything but Lock) ask first, inside their own
row or card: "Reboot now?" with Cancel chosen. Nobody wants an accidental
reboot because a pointer had opinions.

Both shapes arrive and leave through `components/QreepEntrance.qml`. The
controller keeps the panel loaded for `exitDuration` after closing, so the exit
plays; while it does, clicks and keys go to whatever is underneath.

## Files

* `Power.qml` - feature controller, service owner, and lazy panel host. Picks
  the shape when it opens and keeps the panel alive while it leaves.
* `PowerButton.qml` - bar button.
* `PowerPanel.qml` - both shapes, the action list, keys and the question.
* `PowerIconRing.qml` - an action's icon in a ring.
* `PowerChoice.qml`, `PowerChoices.qml` - the Cancel / go-ahead pair.
* `PowerService.qml` - executes system commands.
* `PowerTheme.qml` - button, sidebar, card, and action tokens.

## Where To Change Things

Change sizes, colours, timings and the glide's spring in `PowerTheme.qml`.
Three of its colours (`action*`) are borrowed by the Upchecker panel.

Change the action list or what each action says in `PowerPanel.qml`. (The small
pieces are their own files: as inline `component` blocks they would not load,
for a reason neither qmllint nor the log names.) Change the
commands in `PowerService.qml`.

Keyboard behavior lives in `PowerPanel.qml`:

* `Up` / `Down` moves through actions.
* On the full-screen page, `Left` / `Right` also moves through the cards.
* `Enter` / `Space` activates the selected action.
* Destructive actions open confirmation with `Cancel` selected first.
* `Left` / `Right` / `Tab` switches between `Cancel` and `Confirm`.
* `Escape` cancels confirmation first, then closes the panel.

## Wiring

`modules/bar/Bar.qml` creates `Power`, passes `power.service` to `PowerButton`,
and asks the controller to toggle the panel. The controller keeps `PowerService`
always alive and creates `PowerPanel` through a `LazyLoader` only while the panel
is open.

Note: This is a bar-owned feature. Sources live under `modules/bar/features/power/`.

Theme is exposed through:

```qml
readonly property QtObject power: PowerFeature.PowerTheme {}
```

## Service Notes

`PowerService.qml` uses `Quickshell.Io.Process` to run:

* `loginctl lock-session`
* `hyprctl dispatch exit`, or `hyprctl dispatch 'hl.dsp.exit()'` when Hyprland
  runs a Lua config (`Hyprland.usingLua`), because the Lua config wants Lua
  dispatches and the old form fails there
* `systemctl suspend`
* `systemctl reboot`
* `systemctl poweroff`

Command output is collected: a non-zero exit logs a warning with stderr (or
stdout, or the exit code), so a failed logout leaves a trace instead of just
not happening.

Layer namespaces: the sidebar is `qreep-blurred-power`, so the shared
`qreep-blurred-.*` rule blurs it (the card is 0.78 opaque, the rest of the
layer transparent). The full-screen page is `qreep-power`: it blurs the
wallpaper itself and must not be blurred twice. The old `qreep-popup-power`
rule in `windows.lua` matches nothing now and can go.

IPC:

```bash
quickshell ipc call qreep-power toggle
quickshell ipc call qreep-power toggleFullscreen
```
