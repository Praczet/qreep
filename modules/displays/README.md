# Displays Module

## What It Does

A window that draws your monitors to scale, like the Displays panel in every
other desktop. Drag a monitor to place it; it snaps to its neighbours' edges, so
a layout cannot have gaps or overlaps. Click one to see its details and to get a
big card with its name in the middle of that physical screen.

The side panel changes mode, scale, rotation, and on/off. Nothing happens until
**Apply**. Then a "Keep these display settings?" prompt appears on every screen
and goes back by itself after 15 seconds, because a bad mode can leave you with
no way to click Cancel.

Monitors that are connected but switched off sit in a row below.

`Ctrl+Enter` swaps the window for a full-screen page and back, like Triage. The
choice is saved as `displays.mode`; the window is the default. The page closes
itself when the countdown starts, so you judge the layout by your desktop. While
the page is open, clicking the monitor it is on does not show the name card,
which would only cover the page.

## Who Owns What

`~/.config/hypr/modules/monitors.lua` decides what gets applied, including on
hotplug and the lid. This module writes a file and asks it to look again:

```text
~/.config/qreep/displays.json   what the layouts are (written here)
hyprctl reload                  monitors.lua reads the file and applies
```

Do not call `hyprctl keyword monitor` from here to get your way. Disabling an
output fires `monitor.removed`, Lua re-applies, and your change is gone a second
later.

A saved profile applies to one exact combination: the same external monitors
(by EDID description, because port names change with the dock) and the same lid
state. Each combination can hold several profiles; `"active": false` marks the
ones not in use. Anything else falls through to the hardcoded profiles in
`monitors.lua`, including a missing or broken file. Delete the file and you are
back to where you started.

## Profiles

The words at the top are the profiles for the screens connected right now.
The one marked **built-in** is whatever `monitors.lua` picks (Work, Home, USB-C and so on); those
stay there as the fallback. Apply updates the active profile, or creates
`Custom` if Built-in was active. **Save as new** keeps the current arrangement
under the typed name.

Switching, deleting the active profile, or anything else that changes the
screens goes through the same countdown. Renaming, or saving a copy of what is
already on screen, just writes the file.

Elsewhere: right-click the bar's monitor pill for the same list, **System >
Displays** in Orbit (`itemsFrom` calling `orbitProfiles`), and **Next display
profile** in KIP's `/qreep`.

```json
{
  "version": 1,
  "layouts": [
    {
      "name": "Custom",
      "active": true,
      "lid": "closed",
      "connected": ["Dell Inc. Dell U4919DW 6PNMXH3"],
      "monitors": [
        { "description": "Dell Inc. Dell U4919DW 6PNMXH3", "enabled": true,
          "mode": "5120x1440@59.98", "x": 0, "y": 0, "scale": 1, "transform": 0 }
      ]
    }
  ]
}
```

During the countdown the entry also has `trialUntil` (epoch seconds), `previous`,
and `rollback` (the whole list as it was). If Qreep restarts mid-countdown, it asks again, or goes back if the
time ran out. If Qreep is simply gone, Lua ignores the trial once that time
passes and uses `previous`, or the hardcoded profile if there was none. Lua only
looks on its next apply (hotplug, lid, reload), so that is a safety net, not a
timer.

## Files

* `Displays.qml` - scope/controller, IPC, open state, lazy surfaces.
* `DisplaysService.qml` - monitors, the draft, snapping, saving, the countdown.
* `DisplaysBody.qml` - everything shown: profiles, canvas, off row, controls.
* `DisplaysWindow.qml` - the floating window around it.
* `DisplaysPanel.qml` - the full-screen page around it.
* `DisplaysMonitorCard.qml` - one monitor, with its drag handling.
* `DisplaysConfirm.qml` - the keep/go back prompt, one per screen.
* `DisplaysIdentify.qml` - the big name card, one per screen.
* `DisplaysTheme.qml` - sizes, timings, colors.

## IPC

```bash
quickshell -c qreep ipc call qreep-displays toggle
quickshell -c qreep ipc call qreep-displays showMe
quickshell -c qreep ipc call qreep-displays hideMe
quickshell -c qreep ipc call qreep-displays toggleMode   # window or page
quickshell -c qreep ipc call qreep-displays refresh
quickshell -c qreep ipc call qreep-displays activate "Desk"   # or built-in
quickshell -c qreep ipc call qreep-displays next
quickshell -c qreep ipc call qreep-displays orbitProfiles
quickshell -c qreep ipc call qreep-displays keep     # during the countdown
quickshell -c qreep ipc call qreep-displays revert   # during the countdown
quickshell -c qreep ipc call qreep-displays state
```

## Geometry

Rectangles use logical size: pixels divided by scale, with width and height
swapped when rotated. That is the space Hyprland positions monitors in, so a
scaled screen still lines up with its neighbour.

## Validation

```bash
qmllint modules/displays/*.qml
quickshell -c qreep ipc call qreep-displays state
```
