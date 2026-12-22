# Upchecker Feature

## What It Does

Shows update status in the right bar slot. Clicking opens a card hanging from
the bar (it drops out of it, on whichever edge the bar sits): how many updates
wait, what the update will ask of you afterwards, a summary by size
(`● 99 big · ● 101 new · ○ 101 rebuilds`; click one to show only that size, again
to show all), and the packages. Those that need a reboot or a new session come
first, marked `↻ reboot` / `↻ log out`; then the biggest changes; then by name,
counting the way a person does (2 before 11). Each row shows `old → new` with the part that moved lit
up, coloured by size: amber when the first number moved, the accent for a new
release, a hollow dot for a rebuild of the same version.

The chosen row opens up in place: description, what needs it, what it depends
on, where it comes from, its link, and the latest triage decision. A soft
highlight glides between rows. `↑↓` chooses; typing opens the filter (`~` at the
start hides what matches); `Esc` closes the filter, then clears it, then the
size choice, then the card. One button at the bottom runs the configured update command.

When Qreep Triage is connected, rows carry the latest triage decision as a small
badge, `Triage` at the top opens Triage on the Updates category, and `Show in
Triage` in an opened row opens it on that package.

The card arrives and leaves through `components/QreepEntrance.qml`; the
controller keeps it loaded for `exitDuration` after closing so the exit plays.

## Files

* `UpcheckerButton.qml` - bar button.
* `UpcheckerTooltip.qml` - the hover body: how many wait, biggest changes first
  (amber: the first number moved; accent: a new release; hollow: a rebuild of the
  same version), the part of the version that moved lit up, and whether the update
  will want a reboot or a new session afterwards (same package lists as
  `restart-check`).
* `Upchecker.qml` - feature controller, service owner, and lazy panel host. Keeps
  the panel alive while it leaves.
* `UpcheckerPanel.qml` - the card, layer namespace `qreep-blurred-upchecker`.
* `UpcheckerQuietButton.qml` - the small outlined buttons (Refresh, Triage).
* `UpcheckerVersions.qml` - how big a change is, the sort, the lit-up part, and
  the "afterwards" line. Shared by the tooltip and the panel; tested in
  `tests/tst_upchecker_versions.qml`.
* `UpcheckerService.qml` - update/restart checks, package details, commands.
* `UpcheckerTheme.qml` - command names, tooltip and card sizes, colours, the pulse.

## Where To Change Things

Change commands and restart package groups in `UpcheckerTheme.qml`. The
controller passes those theme values into `UpcheckerService`.

Change package parsing, restart logic, caching, and IPC in
`UpcheckerService.qml`. Change panel layout and filter behavior in
`UpcheckerPanel.qml`.

## Wiring

`modules/bar/Bar.qml` creates `Upchecker`, passes `upchecker.service` to
`UpcheckerButton`, and asks the controller to toggle the panel. The controller
keeps `UpcheckerService` always alive and creates `UpcheckerPanel` through a
`LazyLoader` only while the panel is open.

Note: This is a bar-owned feature. Sources live under `modules/bar/features/upchecker/`.

Theme is exposed through:

```qml
readonly property QtObject upchecker: UpcheckerFeature.UpcheckerTheme {}
```

## Service Notes

The service uses `Quickshell.Io.Process` to run `checkupdates`, package detail
commands, restart checks, and the configured update command.

The default update path is:

```text
Upchecker Update button -> kitty update-btw   (QreepTheme.terminal)
```

`update-btw` is Adam's local helper at `~/.local/bin/update-btw`, not a repo
script. For Qreep Polkit to handle the password prompt, that helper runs `paru`
with `pkexec` as its privileged command:

```bash
paru --sudo /usr/bin/pkexec -Syu --needed
```

That keeps `paru` running as the user while the root-owned pacman step asks
Polkit for authentication. Qreep's Polkit module does not grant root access to
Upchecker directly; it only becomes the graphical agent for commands that
already use Polkit. If `update-btw` goes back to plain `sudo`, the nice dialog
will sit there looking unemployed.

Triage reuses the same `UpcheckerService.update()` path for its Updates view
button. There should be one update command path, because two local update
buttons disagreeing would be impressively annoying and not useful.

IPC target:

```bash
quickshell ipc call qreep-upchecker refresh
quickshell ipc call qreep-upchecker toggle
quickshell ipc call qreep-upchecker update
```

The panel namespace is:

```qml
WlrLayershell.namespace: "qreep-popup-upchecker"
```
