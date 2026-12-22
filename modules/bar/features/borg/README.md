# Borg Feature

## What It Does

Shows Borg backup status in the right bar slot. One gesture, and nothing
hidden behind the others, because nobody remembered what right click did:

| Gesture | Does |
| --- | --- |
| Hover | a card: how long since the last backup (amber after two days), the run's target, time, length and new data, skipped files, four weeks of beads in the Backup page's colours, each target with its last run, and the next backup and check. Facts from `tools/backup/backup.py overview`, read again on each hover |
| Left click | the Borg panel |
| Right click | nothing, on purpose |

The panel shows borg-pulse's status card (target, repo, last backup, archive)
while idle and the backup progress while a backup runs. It always has two
buttons: **Check again** (re-run `borg-pulse`) and **Back up now** (disabled
while one runs). Opened by a click it takes focus, so Escape or a click
elsewhere closes it. A starting backup opens it by itself without taking
focus, so it never steals your typing.

## Files

* `Borg.qml` - bar pill.
* `BorgService.qml` - runs status/backup commands and owns parsed state.
* `BorgPanel.qml` - the left-click panel: status card, progress, actions.
  **Details** opens the full backup page (`modules/backup/`).
* `BorgTooltip.qml` - the hover card; no Quickshell imports, so it renders offscreen.
* `BorgTheme.qml` - Borg-specific sizes, colors, timings, and commands.

## Where To Change Things

Change commands and timings in `BorgTheme.qml`:

```qml
backupCommand
backupStatusBackend
backupStatePath
backupPanelHideDelay
refreshInterval
```

Change status parsing in `BorgService.qml`. Change the pill icon/text rendering
in `Borg.qml`. Change the panel layout in `BorgPanel.qml`.

## Wiring

`modules/bar/Bar.qml` creates `BorgService`, passes it to `Borg`, and hosts
`BorgPanel`.

Note: This is a bar-owned feature. Sources live under `modules/bar/features/borg/`.

Theme is exposed through:

```qml
readonly property QtObject borg: BorgFeature.BorgTheme {}
```

## Service Notes

`BorgService.qml` uses `Quickshell.Io.Process` to run `borg-pulse --qreep` and
expects JSON. It exposes an IPC target:

```bash
quickshell ipc call qreep-borg togglePanel
quickshell ipc call qreep-borg backup
quickshell ipc call qreep-borg refresh
quickshell ipc call qreep-borg showProgress
quickshell ipc call qreep-borg hideProgress
quickshell ipc call qreep-borg toggleProgress
```

The service deliberately prefers structured JSON. Parsing Pango text is a hobby
for people with stronger wrists.

## Backup Progress State

`BorgService.qml` watches:

```text
~/.cache/qreep/borg/state.json
```

That file is the bridge between `borg-to-borg-backup` and Qreep. File watching
handles ordinary changes. Because the writer atomically replaces the file,
Qreep also reloads it every second during a backup and every ten seconds while
idle. These are in-process reads, not a fresh `cat` subprocess each time. A
backup started from cron or a systemd service can therefore still update the
bar without restoring the old idle CPU treadmill. The Borg pill is not the
center of the universe, despite its ambitions.

If `state.json` says `running` but `final.json` contains a finished archive with
the same archive name, Qreep treats the backup as successful. This is a guard
against interrupted shell wrappers and atomic state writes getting out of order.
Small mercy, but we take those.

Expected state shape:

```json
{
  "state": "running",
  "archive": "arch-adam-2026-07-01-145501",
  "profile": "work",
  "updatedAt": "2026-07-01T12:55:12Z",
  "message": "Starting Borg backup",
  "currentPath": "/home/adam/example",
  "files": 1234,
  "originalSize": 123456789,
  "compressedSize": 1234567,
  "deduplicatedSize": 12345
}
```

The panel opens by itself when a backup starts. Hiding it (`hideProgress`,
`togglePanel`, Escape) sticks for that backup, including its final result, so
the one-second poll cannot bring it back. Left click, `showProgress`, or the
next backup opens it again. `backup` starts one from IPC (KIP, Orbit) and
answers "already running" instead of starting a second.

Terminal states use:

```json
{
  "state": "success",
  "archive": "arch-adam-2026-07-01-145501",
  "profile": "work",
  "finishedAt": "2026-07-01T12:58:12Z",
  "rc": 0
}
```

Supported states:

* `running` - opens/keeps the panel on its progress view.
* `success` - shakes the pill, refreshes normal Borg status, waits two seconds,
  then hides the panel.
* `error` / `failed` - same as success, but styled as failure.

While `state` is `running`, `BorgService.qml` treats that state file as
authoritative and skips normal `borg-pulse` refreshes. `borg-pulse` checks the
latest archive and may fail while the backup command owns the Borg lock. That is
not a real backup failure; it is Borg saying “occupied, go bother someone else.”

The `profile` field should be `home`, `work`, or `unknown`. `borg-env` already
sets `BORG_TARGET`, and `borg-to-borg-backup` writes that value into the state
file.
