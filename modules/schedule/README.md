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
| `doing` | The `do` action runs, and is waited for (up to 30 s). |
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
      "onShould": { "exec": ["quickshell", "-c", "fovara", "ipc", "call", "fovian", "runSequence", "night-light-visit"] },
      "canTimeoutSeconds": 90,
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
| `group` | Tasks in one group replace each other; see below. Optional. |
| `onShould` | Action that starts the gate. Optional; without it there is no gate. |
| `canTimeoutSeconds` | How long the gate may stay closed. Default 90. |
| `do` | The change. Required. |
| `onDone` | Action after the change. Optional, not waited for. |

Actions use Orbit's two words: `exec` (argv, no shell, `~/` expanded) or `ipc`
(this Qreep's IPC, for example `["qreep-nightlight", "preset", "night"]`).

## When a task is due

A task is due when its latest occurrence (today at `at`, or yesterday if that
has not come yet) is newer than its `lastDoneAt`. So a 22:00 missed while the
laptop slept still runs when it wakes at 23:30. The clock is checked every 15 s.

- **Groups:** within a group, only the task whose time came most recently may
  run. Starting the laptop at 08:40 runs `day`, never last night's `night`.
  Ungrouped tasks each catch up on their own.
- **New tasks wait:** a task seen for the first time is stamped done as of now,
  so saving the config never fires anything by itself. Use `run` to try one.
- **Restarts:** a task caught mid-run by a shell restart starts again from
  `should` if it is still due.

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

- There is no UI. `list` and the state files are the window into it.
- Times are local; `occurrence` and `lastDoneAt` are stored in UTC (ISO 8601).
