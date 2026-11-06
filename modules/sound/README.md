# Sound

`qreep-sound`: which output and which input are the default. One service, two
faces: a small keyboard-first picker, and JSON for Orbit's `itemsFrom`.

Volume and mute stay with the bar's volume pill. Per-app streams, profiles and
everything else stay with `pavucontrol`; the picker opens it on `M`.

## Picker

Opened by right-clicking the volume pill, by IPC, or from KIP (**Sound
devices**). A centred panel on the focused monitor: outputs, then inputs, the
current ones ticked.

| Key | Does |
| --- | --- |
| `Up` / `Down` (`Tab`) | move through outputs and inputs as one list |
| `Enter` | make it the default and close |
| `Space` / click | make it the default, stay open |
| `M` | close and open `pavucontrol` |
| `Escape` / click outside | close |

## IPC

```bash
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-sound toggle
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-sound state
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-sound setOutput 53
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-sound setInput 61
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-sound orbitOutputs
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-sound orbitInputs
```

`state` lists devices with their PipeWire ids; `*` marks the default. The ids
are PipeWire's and can change when a device is replugged, so scripts should
ask `state` rather than remember a number.

## Orbit

```json
{ "name": "Audio output", "icon": "audio-speakers",
  "itemsFrom": { "ipc": ["qreep-sound", "orbitOutputs"] } }
```

`orbitOutputs` / `orbitInputs` print one node per device, with `"active": true`
on the current one and an `ipc` action that makes it the default. See
`modules/orbit/README.md` for `itemsFrom`.

## Files

```text
modules/sound/
├── Sound.qml        # Scope: its own SoundService, IPC qreep-sound, lazy picker
├── SoundPanel.qml   # the picker
├── SoundTheme.qml   # panel tokens
└── README.md
```

Device lists, switching and the Orbit JSON live in `core/SoundService.qml`.

## Notes

- Sound has its own `SoundService` instance; the bar has another. PipeWire is
  one daemon, so they agree, and the picker does not need the bar alive.
- Icons are guessed from the device name (headset, headphones, HDMI/DP,
  otherwise speakers), because PipeWire mostly says `audio-card`.
