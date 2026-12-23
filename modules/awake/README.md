# Awake

`qreep-awake`: keeps the screen awake while somebody asks. hypridle dims at
2 minutes, locks at about 4 and suspends at 8; this holds all of that off.

It is Quickshell's `IdleInhibitor`, nothing else. No `systemd-inhibit`, no
fake mouse jiggles, no extra daemon.

## Who holds it

| Holder | When |
| --- | --- |
| you | `start`, `startFor <duration>`, `toggle`; until `stop` or the time runs out |
| record | while a recording runs (`shell.qml` passes `record.service.recording`) |

Any holder keeps it on. `stop` drops only your hold; a recording's hold ends
with the recording.

Nothing is saved. A restarted shell forgets your hold, on purpose: a forgotten
"stay awake" is how laptops cook in bags.

## IPC

```bash
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-awake toggle
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-awake start
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-awake startFor 1h30m
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-awake stop
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-awake state
```

Durations: `30m`, `1h`, `1h30m`, `90s`; a bare number is minutes.

KIP lists **Stay awake** and **Stay awake for** (30m / 1h / 2h) under System.

## Bar pill

`modules/bar/features/awake/AwakeButton.qml`, runtime pill `awake`, center
slot. It exists only while something holds the screen awake: a cup, plus the
time left when your hold has an end. Left click drops your hold.

The tooltip (`AwakeTooltip.qml`) shows the time left with a line that drains, or
"Awake" when the hold has no end. When you and a recording both hold it, it
lists both.

## Files

```text
modules/awake/
├── Awake.qml        # Scope: holders, IdleInhibitor, IPC qreep-awake
├── AwakeTheme.qml   # pill icon, sizes, colours
└── README.md
```

## Notes

- The inhibitor hangs off the bar window, the one surface that is always
  mapped. While the bar is being rebuilt (monitor unplugged) there is a short
  gap with no inhibitor.
- Browsers already inhibit idle while a video plays. This is for everything
  that does not: builds, long reads, a dashboard you are watching.
