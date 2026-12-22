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
| Esc | close |
| R | read again |
| M | mount the latest backup at `/tmp/borg-last`, or unmount it |
| O | open the mounted folder |
| click a command | copy it |

## What it shows

* **Three numbers:** age of the last backup, days backed up out of the last 28,
  and how much all archives take on the target.
* **Four weeks:** a bead per day. Full means backed up, hollow means skipped
  (no target in reach), red means failed, a small dot means the timer never ran.
  Hover a bead for the day.
* **Targets:** Home NAS and Atlas share, which one is in reach and which one
  `borg-env` would pick (home first). Only the newest run records where it
  went, so the other target says "no backup on record". That is not news about
  the target; nobody wrote it down.
* **The rules:** schedule and next run, the weekly check (and whether the last one
  finished), retention, sources, excludes, compression.
* **Getting things back:** four recipes with the real commands.

## Where the facts come from

`tools/backup/backup.py overview` prints JSON. It reads, and only reads:

* `~/.cache/qreep/borg/final.json`, `state.json`, `warnings.json`, written by
  `borg-to-borg-backup`;
* the journal of `borg-backup.service` and `borg-check.service`;
* `systemctl --user show` for the two timers;
* the flags in `~/.local/bin/borg-to-borg-backup`, `borg-prune` and `borg-env`,
  so the card shows the rules that run, not a copy that drifts.

It never runs `borg`. Opening the repository needs the network and the
passphrase, and it would wait on the lock while a backup runs. A part it cannot
read is listed under the page, never shown as fine.

Mounting is the one thing the page does. It runs the same `borg-mount-last` /
`borg-umount-last` the recipes name. Borg keeps the repository locked while it is
mounted, so unmount when done or the next backup waits.

## Files

* `Backup.qml`: controller. IPC, the reader and mount processes, the lazy page.
* `BackupPanel.qml`: the page.
* `BackupWave.qml`: four weeks as beads on a wave.
* `BackupText.qml`: wording (ages, dates, sizes, the verdict), tested in
  `tests/tst_backup_text.qml`.
* `BackupTheme.qml`: sizes and colours, QuestLog's family.
* `tools/backup/backup.py`, `tools/backup/test_backup.py`: the facts.
