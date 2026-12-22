# Doctor

`qreep-doctor`: tells you when something is wrong with the machine. When nothing is,
there is no pill, no icon and no "all fine" message.

## Use

A stethoscope with a number appears in the bar: amber for a warning, red for urgent.
It stays until the problem is gone. Click it for the card: what is wrong, since when it
was noticed, what happens if you leave it, and a command to start with. Nothing is
fixed or deleted for you.

```bash
quickshell -c qreep ipc call qreep-doctor toggle
quickshell -c qreep ipc call qreep-doctor check
quickshell -c qreep ipc call qreep-doctor state
quickshell -c qreep ipc call qreep-doctor later disk 1d
```

The page, in the QuestLog journal's family: a heartbeat line (calm when all is well, one
beat per warning, taller red ones for urgent), one number, and a card per problem. The
chosen problem is wide; click the command line to copy it. ←→, ↑↓ or Tab choose, C or
Enter copies the command, D hides the problem until tomorrow, W until next week, Esc
closes. It blurs the wallpaper itself (layer `qreep-doctor`), like the journal. KIP has it as **Doctor: what is wrong**.

One notification per problem, when it starts. Another only if it goes from warning to
urgent, or comes back after it was fixed.

## What it checks

Every 5 minutes, and when the card opens:

| Check | Warning | Urgent |
| --- | --- | --- |
| disk `/` | under 5% free | under 2% |
| services | a failed system or user unit (not apps from a launcher) | |
| Borg | no backup for 3 days, the last one failed, or it skipped files | no backup for 7 days |
| database dumps | one from `arch-recovery`'s list is older than 2 days | |
| snapshots | one of `/` or `/home` is older than 30 days | |

Old backups and dumps must stay old for an hour before you hear of it. After a weekend
the laptop deserves the chance to catch up first.

A line at the bottom of the card names what a check could not look at, which is not the
same as fine. Snapshots need permission once per snapper config; `ALLOW_USERS` also lets
your user create and delete snapshots without sudo:

```bash
sudo snapper -c root set-config ALLOW_USERS=adam
sudo snapper -c home set-config ALLOW_USERS=adam
```

## Arriving and leaving

Pieces are born one after another (rise, grow with a small overshoot, numbers count up, lines draw themselves) and leave in reverse, in about a second, so you can watch them go. While it leaves, clicks and keys already go to what is underneath. The timing is shared with the other full-screen pages in `components/QreepEntrance.qml`; the durations are `enterDuration` and `exitDuration` in the theme.

## Files

* `tools/doctor/doctor.py` - the checks. A new one is a function in `CHECKS`.
* `tools/doctor/test_doctor.py` - its tests, part of `scripts/check`.
* `Doctor.qml` - IPC, the timer, the notification.
* `DoctorButton.qml` - the pill, hosted by `Bar.qml` as `doctor`.
* `DoctorTooltip.qml` - the pill's hover card: the count, then up to four problems with their level down the side, when each was noticed, what it means and the command to look closer.
* `DoctorPanel.qml`, `DoctorAction.qml` - the page and its put-off buttons.
* `DoctorPulse.qml` - the heartbeat line.
* `DoctorTheme.qml` - sizes, colours, the interval.

Notes on since-when and put-off problems: `~/.local/state/qreep/doctor.json`. Delete it
and the doctor forgets both, nothing worse. Borg's warnings come from
`~/.cache/qreep/borg/warnings.json`, written by `borg-to-borg-backup`.
