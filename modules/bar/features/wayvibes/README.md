# Wayvibes pill

A bar switch for key and click sounds. `~/.local/bin/wayvibes-manager` does the
real work (finds the keyboard, picks the profile and soundpack, keeps the pid
files); the pill only asks it and tells it start or stop.

| Gesture | What happens |
| --- | --- |
| Hover | a card (`WayvibesTooltip.qml`): Clicking or Silent, the profile, then keyboard (with its device) and mouse, each on or off with its volume as a bar; it updates in place when a click changes the state |
| Left click | `wayvibes-manager stop` if anything plays, `start` otherwise |
| Right click | Popup: on/off switch and a volume slider each for keyboard and mouse |

The icon is a keycap with a speaker on it: sound waves when on, no waves
(dimmed) when off, and red when the script failed. The SVGs live in
`assets/bar/qreep_wayvibes_{on,off}_icon.svg`. They are drawn white on purpose
and tinted in QML through `MultiEffect` colorization, so Bloom recolours them
like any glyph. Redraw them in white, or the tint comes out muddy.

Status is polled every 30 seconds while the pill is visible, so plugging in
another keyboard shows up without a click. Starting again re-detects the
profile; that is the script's job, not the pill's.

The script is run as `bash wayvibes-manager ...`, not executed directly. A blank
line above its shebang makes `exec` refuse it, and an interactive shell hides
that by quietly falling back. Fix the script and this still works.

## Volume

`wayvibes` only takes volume at start (`-v`), so changing it through the script
means a restart per slider step. Qreep goes around that: each `wayvibes` process
plays through its own PipeWire stream, and the service sets that stream's volume
live. The script's `-v` stays the base level; the slider scales on top of it.

- Both streams are called `wayvibes`. The service tracks them by name, which
  binds them, and then tells keyboard from mouse by `application.process.id`
  against the pids from `status --json`.
- Nothing but the role is remembered. Pids and PipeWire ids change on every
  restart, so the stream is found again each time and gets the saved volume as
  soon as it is bound.
- A stream nobody can place (Wayvibes restarted outside Qreep) makes the service
  ask `status --json` again, even while the pill is hidden. Once per new stream,
  not on a timer.
- While Platen's typewriter types, or its sound is off, the keyboard goes to 0
  (`keyboardMuted`) and then back to the saved value. Nothing is written.
- Saved as whole percent in `settings.json`: `bar.wayvibes.keyboardVolume` and
  `bar.wayvibes.mouseVolume`, default 100 (not written). The popup saves when you
  let go of the slider and only previews while dragging. QyUI's Wayvibes page
  edits the same two keys.
- A device that is not running keeps its slider, greyed out. The value applies
  the next time it starts.

## IPC

```bash
quickshell -c qreep ipc call qreep-wayvibes toggle
quickshell -c qreep ipc call qreep-wayvibes start
quickshell -c qreep ipc call qreep-wayvibes stop
quickshell -c qreep ipc call qreep-wayvibes refresh   # pulses the pill
quickshell -c qreep ipc call qreep-wayvibes state     # JSON, with volumes
quickshell -c qreep ipc call qreep-wayvibes togglePopup
quickshell -c qreep ipc call qreep-wayvibes setVolume keyboard 60   # 0-100, saved
```
