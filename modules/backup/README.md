# Backup

One page for "how do my backups work again": how old the last backup is, four
weeks of runs, where they go, the rules, and how to get a file back. The bar's
Borg pill stays the daily glance; this is the page you open twice a year, on the
day it matters.

```bash
quickshell -c qreep ipc call qreep-backup toggle    # also: Details in the Borg panel
```

| Key | Does |
| --- | --- |
| ← → | walk the days (also the ‹ › buttons, or click a bead; click it again to let go) |
| Esc | close |
| R | read again |
| M | mount the latest backup at `/tmp/borg-last`, or unmount it |
| O | open the mounted folder |
| click a command | copy it |

## What it shows

* **Three numbers:** age of the last backup, days backed up out of the last 28,
  and how much all archives take on the target.
* **Four weeks:** a bead per day, coloured by target as the legend above it says (the colours follow the theme), hollow means skipped
  (no target in reach), red means failed, a small dot means the timer never ran.
  Hover a bead for the day.
* **Targets:** Home NAS and Atlas share, which one is in reach, which one
  `borg-env` would pick (home first), and when each last got a backup.

  Since 22 Dec 2026 the backup script logs `Borg target: home|work` and appends
  each run's sizes to `~/.local/state/borg/history.jsonl`. Older runs never
  said where they went, so `backup.py` works it out: archive names are unique,
  so prune lists that share a name come from the same repository. A group named
  by a known run (the history file, `final.json`) and a group used in turns
  with it in the same weeks are the two targets. A repository from before that
  (the old Atlas one, replaced on 19 Aug) stays "unknown". Bead sizes come only
  from the history file, so they start with the first run after that change.
* **The rules:** schedule and next run, the weekly check (and whether the last one
  finished), retention, sources, excludes, compression.
* **Getting things back:** four recipes with the real commands.

## Where the facts come from

`tools/backup/backup.py overview` prints JSON. It reads, and only reads:

* `~/.cache/qreep/borg/final.json`, `state.json`, `warnings.json` and
  `~/.local/state/borg/history.jsonl`, written by `borg-to-borg-backup`;
* the journal of `borg-backup.service` (100 days, with prune's archive lists)
  and `borg-check.service`;
* `systemctl --user show` for the two timers;
* the flags in `~/.local/bin/borg-to-borg-backup`, `borg-prune` and `borg-env`,
  so the card shows the rules that run, not a copy that drifts.

It never runs `borg`. Opening the repository needs the network and the
passphrase, and it would wait on the lock while a backup runs. A part it cannot
read is listed under the page, never shown as fine.

Mounting is the one thing the page does. It runs the same `borg-mount-last` /
`borg-umount-last` the recipes name. Borg keeps the repository locked while it is
mounted, so unmount when done or the next backup waits.

## Arriving and leaving

Pieces are born one after another (rise, grow with a small overshoot, numbers count up, lines draw themselves) and leave in reverse, in about a second, so you can watch them go. While it leaves, clicks and keys already go to what is underneath. The timing is shared with the other full-screen pages in `components/QreepEntrance.qml`; the durations are `enterDuration` and `exitDuration` in the theme.

## Files

* `Backup.qml`: controller. IPC, the reader and mount processes, the lazy page.
* `BackupPanel.qml`: the page.
* `BackupWave.qml`: four weeks as beads on a wave.
* `BackupText.qml`: wording (ages, dates, sizes, the verdict), tested in
  `tests/tst_backup_text.qml`.
* `BackupTheme.qml`: sizes and colours, QuestLog's family.
* `tools/backup/backup.py`, `tools/backup/test_backup.py`: the facts.
