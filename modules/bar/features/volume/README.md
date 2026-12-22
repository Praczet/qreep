# Volume Feature

## What It Does

Shows output volume state in the right bar slot. Left click toggles sink mute,
scroll changes sink volume, and right click opens the Sound device picker
(`modules/sound/`), which opens `pavucontrol` on `M`.

Volume state itself lives in `core/SoundService.qml` so OSD and future audio
surfaces can share the same PipeWire state instead of each asking the desktop a
slightly different question.

## Files

* `VolumeButton.qml` - bar pill, click/scroll handling, tooltip wiring.
* `VolumeTooltip.qml` and `VolumeTooltipBar.qml` - the hover card: the output level large (struck through and amber "muted" when muted), a bar to the service's maximum with a mark at 100% and the part past it in amber, the output's name and how many others exist, then the microphone the same way, smaller.
* `VolumeTheme.qml` - icon sizing and spacing.
* `core/SoundService.qml` - shared PipeWire sink/source state and controls.

## Wiring

`modules/bar/Bar.qml` creates `core/SoundService`, passes it to `VolumeButton`,
asks the Sound module for its picker on right click (or opens `pavucontrol`
when there is no Sound module), and forwards volume feedback to
`modules/osd/Osd.qml` through `shell.qml`.

This is a bar-owned feature, with shared audio state in `core/`.

Theme is exposed through:

```qml
readonly property QtObject volume: VolumeFeature.VolumeTheme {
    qreep: rootBarTheme.qreep
}
```

## Service Notes

`SoundService.qml` uses:

```qml
import Quickshell.Services.Pipewire
```

It exposes sink/source volume, mute state, labels, icons, and helper methods for
changing volume or mute state. `VolumeButton.qml` currently uses the sink side.

There is no IPC target for volume yet. Use the bar control or OSD helper paths.
