# Night Light

`qreep-nightlight`: a remote for `hyprsunset`, which Hyprland starts
(`autostart.lua`) and which keeps the real state. Qreep asks it for the
temperature, sets a new one, or switches it to identity (no colour change).

Nothing is saved here. A restarted hyprsunset starts at its own default,
6000 K, which is already a mild filter, so the pill shows from the start.

## Pill

`modules/bar/features/nightlight/NightLightButton.qml` (popup:
`NightLightPopup.qml`), runtime pill
`nightlight`, right slot after the monitor profile. Shown while hyprsunset
answers: just a moon that warms toward amber with the screen, or a dim moon
struck through when off. The temperature itself is in the tooltip and the
popup. It stays when off, so the way back is one click.

The tooltip (`NightLightTooltip.qml`) is a card: the temperature tinted like
the moon, a scale from 2500 K to neutral with the presets marked and a dot
where the screen is now, and the two gestures.

| Gesture | Does |
| --- | --- |
| Left click | popup: On/Off switch, and while on Soft / Warm / Night with the current one ticked |
| Scroll up | 250 K warmer |
| Scroll down | 250 K cooler; reaching 6500 K turns it off |

That is all of it, and the tooltip says so. No right click to forget. The
popup stays open after a pick so presets can be compared; Escape or a click
elsewhere closes it.

## IPC

```bash
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-nightlight preset warm   # soft 5000, warm 4000, night 3000, off
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-nightlight set 4500
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-nightlight warmer
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-nightlight cooler
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-nightlight toggle         # off, or back to the last warm value
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-nightlight state
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-nightlight orbitPresets
```

`set` clamps to 2500–6500 K. KIP lists **Night light** (presets) and **Night
light temperature** (any value; 3000/4000/5000 are suggestions) under System.

## Orbit

```json
{ "name": "Night light", "icon": "redshift",
  "itemsFrom": { "ipc": ["qreep-nightlight", "orbitPresets"] } }
```

Soft, Warm, Night and Off, with the current one marked active.

## Files

```text
modules/nightlight/
├── NightLight.qml        # Scope: hyprsunset queries/commands, IPC qreep-nightlight
├── NightLightTheme.qml   # kelvin range, presets, pill/popup tokens, warm tint
└── README.md
```

## Notes

- hyprsunset can be told `identity` but not asked whether it is in it, so
  "off" is what Qreep did last. If something else changes hyprsunset, run
  `refresh` (it re-reads the temperature; it cannot see identity).
- The amber in the moon is a literal in the theme file. The palette has no
  warm colour, and the moon needs one.
