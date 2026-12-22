# MonitorProfile Feature

## What It Does

Shows the active monitor layout as compact display icons. External displays use
`󰍹`; internal displays use `󰌢`. The service sorts monitors by layout position
before rendering, because unordered monitor icons are a small crime.

Left click toggles the Displays window (`modules/displays/`). Right click opens
`MonitorProfilePopup.qml`, a list of the profiles for the connected screens.

Hover shows the profile's name, why it was chosen (the reason `monitors.lua`
passed: config load, a screen plugged in or out, the lid), and a small map of
the screens drawn to scale where they are. Outputs the profile turned off
(`eDP-1 off` in its detail) are dashed outlines beside them. Sizes and places
come from Quickshell's screen list, names from the profile file.

## Files

* `MonitorProfileButton.qml` - bar pill.
* `MonitorProfileService.qml` - watches runtime JSON and derives display text.
* `MonitorProfileTooltip.qml` - the hover body: name, reason, the map.
* `MonitorProfileTheme.qml` - icon size, pulse animation, tooltip sizes and colours.

## Where To Change Things

Change icon sizes and animation timings in `MonitorProfileTheme.qml`. Change
JSON interpretation, sorting, tooltip text, or icon mapping in
`MonitorProfileService.qml`.

## Wiring

`modules/bar/Bar.qml` creates `MonitorProfileService` and passes it to
`MonitorProfileButton`.

Note: This is a bar-owned feature. Sources live under `modules/bar/features/monitorprofile/`.

Theme is exposed through:

```qml
readonly property QtObject monitorProfile: MonitorProfileFeature.MonitorProfileTheme {}
```

## Service Notes

The service reads:

```text
${XDG_RUNTIME_DIR:-/tmp}/hypr-monitor-profile-qreep.json
```

QML does not expand that shell expression, so the service uses:

```qml
Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
```

It exposes IPC:

```bash
quickshell ipc call qreep-monitor-profile refresh
quickshell ipc call qreep-monitor-profile update
```

The expected JSON has `profile`, `reason`, `detail`, and a `layout` array with
positions and display metadata.
