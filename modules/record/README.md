# Record

`qreep-record` — screen recording for Qreep, backed by `wf-recorder`. It is the
moving sibling of the Screenshot module: small keyboard-first picker, `slurp`
for the target, `wf-recorder` for the bytes, and a bar pill that exists only
while a recording is actually running.

This module is deliberately boring. One dot, one clock, no timeline editor.

## Requirements

- `wf-recorder` — records, and finalizes the container cleanly on SIGINT
- `slurp` — picks the region (`slurp`) or a whole output (`slurp -o`)
- `notify-send` — the notification on save

## Use

1. Open the panel with IPC, or from KIP with `/qreep record`. There is no
   Hyprland bind yet; one in `~/.config/hypr/modules/binds.lua` would look like
   `A.exec("CTRL + SHIFT + PRINT", "Screen recorder (qreep)", qreep .. " ipc call qreep-record toggle")`.
2. Left/Right picks the mode: **Region** (any rectangle, drawn with slurp) or
   **Whole output** (a monitor, picked from slurp's output mode).
3. Space changes the audio: **Off**, **What I hear** (everything the current output
   plays, notifications too) or **Microphone** (the current input). One source at a
   time. The choice is remembered across recordings and restarts.
4. Enter starts. The panel closes first, then slurp takes the screen.
5. While recording, a pill sits in the bar's center slot: a breathing red dot
   and the elapsed time.
   - Left click: stop and save.
   - Right click: discard (kills without finalizing and removes the file).
6. On stop, a notification shows the saved path.

## IPC

```bash
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-record toggle
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-record showMe
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-record hideMe
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-record start region
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-record start output
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-record stop
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-record discard
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-record setAudio desktop
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-record state
```

`stop` while still picking (slurp on screen) cancels the pick instead.

In KIP, `/qreep` lists these under **Record**; `start` offers `region` and
`output`, `setAudio` offers `off`, `desktop` and `mic` (`on` still works, and means `mic`). `state` sits under Debug.

## Files

| Path | What |
| --- | --- |
| `~/Videos/qreep/qreep-<stamp>.mkv` | the recording |
| `~/.cache/qreep/record/state.json` | recording state, so a shell restart can restore the pill honestly |
| `~/.cache/qreep/record/wf-recorder.pid` | who to signal; written by the same `sh` that execs `wf-recorder` |

On a shell restart while recording, the state file is re-read and the pid is
verified with `kill -0`. A dead wf-recorder means the pill stays gone and the
file, if any, is left alone.

While a restored pill is up, the pid is checked every second, so stopping it from there
ends cleanly and a dead recorder takes its pill along.

Known gap: a Qreep reload ends a running recording. Saving any QML file reloads Qreep, so
do not edit it while you record. What was recorded until then is playable, but has no
length. The pid file is also never removed, so a reused pid could be taken for a
recording that ended long ago.

## Structure

```text
modules/record/
├── Record.qml          # Scope/controller: IPC target qreep-record, loadable panel
├── RecordPanel.qml     # keyboard-first picker (mode, audio, Enter/Escape)
├── RecordAudio.qml     # the audio choices and what wf-recorder is told
├── RecordService.qml   # slurp + wf-recorder, state file, signals, notifications
├── RecordTheme.qml     # panel and pill tokens
└── README.md           # this file
```

`RecordButton.qml` in `modules/bar/features/record/` is the bar pill: hidden
while idle, breathing dot + elapsed time while recording. It knows the service
only; stopping and discarding are the service's business. The pill honours the
usual `qreep-bar-pill` show/pin handling, and a IPC-driven stop gives the pill a
one-shot border pulse so you can see the command landed.

`RecordTooltip.qml` beside it is the hover card: elapsed time, what is recorded and with
which sound, the file, and the two clicks.

## Notes

- `wf-recorder` is started as `sh -c '... echo $$ > pid; exec wf-recorder ...'`.
  After the `exec` there is no `sh` left; the pid in the file is
  wf-recorder's. wf-recorder finalizes the file only on SIGINT, and stop
  sends that through the pid file.
- What you hear is `@DEFAULT_MONITOR@`, the microphone `@DEFAULT_SOURCE@`. PipeWire looks
  them up when the recording starts, so it is the output you use then.
- `slurp` runs with `</dev/null`. Without it slurp waits on stdin for
  predefined boxes and never draws, which looks exactly like nothing happening.
- The discard path sends SIGKILL and then removes the file. No half-finalized
  corpses.
- A manual `wf-recorder` outside Qreep is none of this module's business; the
  pid file scoping guarantees that.
