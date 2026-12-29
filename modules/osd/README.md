# OSD Feature

## What It Does

Shows a Quickshell on-screen display message. It supports plain text and JSON
payloads through IPC.

## Files

* `Osd.qml` - layer surface, positioning, display state, and animation.
* `OsdPlayerCard.qml` - what the media keys show: cover, title, artist, and a small
  sign for play, pause, next or previous.
* `OsdLevelCard.qml` - volume, microphone and brightness: a sign, a slim bar, the number.
* `OsdService.qml` - IPC handler, command runners, parsing, and OSD message
  construction.
* `OsdTheme.qml` - sizes, positions, durations, and colors.

## Where To Change Things

Change default position, duration, icon sizing, and panel dimensions in
`OsdTheme.qml`. Change IPC payload handling and backend command parsing in
`OsdService.qml`.

## Wiring

`shell.qml` hosts `Osd.qml` and passes it to the modules that show messages.

Note: This is a top-level module. Sources live under `modules/osd/`.

Theme is exposed through:

```qml
readonly property QtObject osd: OsdFeature.OsdTheme {}
```

## Service Notes

`OsdService.qml` exposes IPC target `osd`:

```bash
quickshell -c qreep ipc call osd showMessage "Message" 3000
```

For anything beyond plain text, send JSON:

```bash
quickshell -c qreep ipc call osd showJSON \
  '{"title":"Tea","message":"It is ready","icon":"alarm-symbolic","position":"middle-right","delta":{"x":-40,"y":100},"durationMs":5000}'
```

Only `message` is required.

| Field | Values | Default |
| --- | --- | --- |
| `title` | text | none |
| `icon` | icon theme name or path | none |
| `size` | `small`, `normal`, `large`; scales text, icon and padding | `normal` |
| `maxWidth` | px; longer messages wrap, longer titles get cut with `…`; ignored when `progress` is set | `600`, scaled by `size` |
| `iconSize` | exact px, not scaled by `size`; ignored when `progress` is set | `30`, scaled by `size` |
| `position` | see below | `bottom` |
| `delta` | `{"x": px, "y": px}`, either may be left out | no offset |
| `durationMs` | ms | `1600` |
| `progress` | `0` to `1`, draws a bar | no bar |

Positions:

```text
top-left      top      top-right
middle-left   middle   middle-right
bottom-left   bottom   bottom-right
```

An unknown position or size falls back to the default. The size factors live in
`OsdTheme.qml` (`sizeScales`).

`delta` moves the card from its position: positive `x` goes right, positive `y`
goes down, whatever the position. The card stops at the screen edge, because an
OSD nobody can see is just a timer.

Progress and system-control helpers are also exposed:

```bash
quickshell -c qreep ipc call osd osdVolume "" ""
quickshell -c qreep ipc call osd osdMic "" ""
quickshell -c qreep ipc call osd osdBrightness 75
quickshell -c qreep ipc call osd osdPlayer play-pause
```

Volume and microphone calls may receive explicit values and mute state. Without
explicit values, the service asks `wpctl` for the current default sink/source.
Player calls ask `playerctl` for metadata, and once more half a second later,
because players answer the key before they have the new title or cover. Tiny command wrappers: useful until
they grow teeth.
