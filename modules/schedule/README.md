# Schedule

`qreep-schedule`: timed changes, such as the night light at 22:00 and off again
at 07:00, with room for others to take part. Qreep owns the change itself.
Anyone else (Mox, a script) joins through a gate, so Qreep never needs to know
who they are.

## The four steps

```text
should ──▶ can ──▶ doing ──▶ done
 (time)   (gate)  (switch)  (tell others)
```

| Step | What happens |
| --- | --- |
| `should` | The time came, or `run` was called. `onShould` runs, if there is one. |
| `can` | Qreep waits for `"canI": "yes"` in the task's state file, re-reading it every second. Anyone may write it: Mox once he has arrived and said his line, a script, or `qreep-schedule allow <id>`. **No `onShould` means no gate**: Qreep says yes itself. After `canTimeoutSeconds` (default 90) it goes ahead anyway and records `timedOut: true`, so a sleeping Mox cannot cancel the night. |
| `doing` | The `do` action runs, and is waited for (up to `doTimeoutSeconds`, default 30). |
| `done` | `lastDoneAt` is stamped and `onDone` runs. Qreep's part ends here; whatever `onDone` starts is its own business. |

## Config

`~/.config/qreep/schedule.json`, watched. A missing file is an empty schedule.

```json
{
  "tasks": [
    {
      "id": "night",
      "at": "22:00",
      "group": "light",
      "onShould": { "exec": ["quickshell", "-c", "fovara", "ipc", "call", "fovian", "runSequence", "night-light-on"] },
      "canTimeoutSeconds": 120,
      "do": { "ipc": ["qreep-nightlight", "preset", "night"] },
      "onDone": { "exec": ["~/.local/bin/qreep-night-done"] }
    },
    {
      "id": "day",
      "at": "07:00",
      "group": "light",
      "do": { "ipc": ["qreep-nightlight", "preset", "off"] },
      "onDone": { "exec": ["wallset", "~/.config/backgrounds/elf_turquoise_5120x1440.png"] }
    }
  ]
}
```

| Field | Meaning |
| --- | --- |
| `id` | Lowercase letters, digits, dashes. Names the state file. |
| `at` | `HH:MM`, every day. |
| `enabled` | `false` switches the task off: its times pass without a run, and switching it back on does not replay them. It still takes its turn in its group. `run` over IPC still works. Optional, default on. |
| `group` | Tasks in one group replace each other; see below. Optional. |
| `onShould` | Action that starts the gate. Optional; without it there is no gate. |
| `canTimeoutSeconds` | How long the gate may stay closed. Default 90. |
| `do` | The change. Required. |
| `doTimeoutSeconds` | How long `do` may run before it is stopped. Default 30; raise it for slow jobs such as Hablo's card generation. |
| `onDone` | Action after the change. Optional, not waited for. |

Actions use Orbit's two words: `exec` (argv, no shell, `~/` expanded) or `ipc`
(this Qreep's IPC, for example `["qreep-nightlight", "preset", "night"]`).

## With Mox

The live night routine is the example above, with Mox on the other side of the
gate. His FoviaSprout recipes `night-light-on` and `night-light-off`:

1. walk him to the `nightlight` pill (he finds it through `qreep-bar-attention
   state`, wherever it sits today);
2. let him say one line about the moment;
3. open the gate with a fixed call, `qreep-schedule allow night` (or `day`).

Qreep then switches, and `onDone` sends him home. If he is on another screen,
the pill is hidden, or Fovara is not running, his recipe fails and the gate
times out, so the light still switches, just later. Mox walks at 60 px/s, so
crossing a 3840 px screen takes about a minute; `canTimeoutSeconds: 120` leaves
room for that and a stumble.

Try it without waiting for 22:00 (this really switches the light and the
wallpaper):

```bash
quickshell -c qreep ipc call qreep-schedule run night
quickshell -c qreep ipc call qreep-schedule state night   # timedOut: false means Mox opened it
```

## When a task is due

A task is due when its latest occurrence (today at `at`, or yesterday if that
has not come yet) is newer than its `lastDoneAt`. So a 22:00 missed while the
laptop slept still runs when it wakes at 23:30. The clock is checked every 15 s.

- **Groups:** within a group, only the task whose time came most recently may
  run. Starting the laptop at 08:40 runs `day`, never last night's `night`.
  Ungrouped tasks each catch up on their own.
- **New tasks wait:** a task seen for the first time is stamped done as of now,
  so saving the config never fires anything by itself. Use `run` to try one.
- **Restarts:** `do` runs as the systemd user unit `qreep-schedule-<id>`, not as a
  child of the shell. A shell that reloads or restarts while the task is `doing`
  follows the unit that is already running, or reads its result if it ended in
  between. Only a run that died with the machine or the session starts again. A task
  caught in `should` or `can` starts again from `should` if it is still due.

## State files

`~/.cache/qreep/schedule/<id>.json`, one per task, written by Qreep on every
step:

```json
{
  "schemaVersion": 1,
  "id": "night",
  "step": "can",
  "canI": "waiting",
  "gated": true,
  "occurrence": "2026-11-06T21:00:00.000Z",
  "stepSince": "2026-11-06T21:00:02.100Z",
  "lastDoneAt": "2026-11-05T21:00:41.900Z",
  "timedOut": false,
  "doExitCode": -1
}
```

Next to it, `<id>.result` holds the last run's occurrence and exit code, written by
the unit. What `do` printed is in `journalctl --user -u qreep-schedule-<id>`.

While `step` is `can`, Qreep takes exactly one thing from outside: `canI`
becoming `"yes"`. To open the gate from a script, write the file atomically,
for example `jq '.canI = "yes"' f > f.x && mv f.x f`, or call `allow`.
Everything else in the file is Qreep's and is overwritten on the next step.

## IPC

```bash
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-schedule list
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-schedule state night
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-schedule run night     # now, whatever the time
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-schedule allow night   # open the gate
```

## Files

```text
modules/schedule/
├── Schedule.qml       # Scope: config, clock, groups, actions, IPC qreep-schedule
├── ScheduleTask.qml   # one task: state file and should/can/doing/done
└── README.md
```

## Notes

- QyUI's Schedule page edits this file (on/off, time, timeout, actions, new and
  deleted tasks) and shows each task's step, last and next run. It rewrites the
  file in the same shape as above: short actions on one line, long ones broken.
  `list` and the state files still work as before.
- Times are local; `occurrence` and `lastDoneAt` are stored in UTC (ISO 8601).
