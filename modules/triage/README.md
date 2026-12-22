# Triage Module

Qreep Triage is a package-maintenance surface for Arch Linux systems.

Its job is not to become a package manager. Its job is to make package state
understandable before anything destructive happens: what is installed, what is
orphaned, what depends on a package, why a package exists, and what decision was
made about it.

The original `rusty-triage` Rust TUI is the reference prototype for the domain
model and safety stance. The Qreep version is an independent Qreep module with
its own helper contract, QML surface, IPC target, theme section, and docs.

## Purpose

Package maintenance often starts with a blunt list and ends with someone hoping
they removed the right thing.

This module should support a slower and more useful workflow:

- inspect package counts and update state;
- find orphaned packages;
- queue packages for review;
- explain why a package exists;
- show direct dependencies and direct reverse dependencies;
- record human decisions;
- keep an append-only history of package queries and local decisions;
- export that history when future Adam wants evidence instead of vibes.

The important part is not automation. The important part is traceable intent.

## Scope

V1 is read-only against the system and writable only to Qreep-owned local state.

Allowed in v1:

- read installed package data;
- read explicit/dependency/orphan counts;
- check pending updates;
- inspect package metadata;
- inspect direct dependencies and direct reverse dependencies;
- write Qreep triage state, decisions, and history files;
- export local triage history.

Not allowed in v1:

- remove packages;
- run `pacman -R`;
- run `paru -R`;
- run `sudo`;
- run `pkexec`;
- apply `plan-remove` decisions;
- hide command failures behind friendly-looking UI text.

If package removal is ever added, it should be a separate design pass with full
command preview, confirmation, logging, and a very clear boundary between
"planning removal" and "performing removal".

## Relationship to rusty-triage

`rusty-triage` provides the starting vocabulary:

- read-only command providers;
- command events with `id`, `provider`, `argv`, timestamp, success state, exit
  code, risk, and trigger;
- package explanations from `pacman -Qi` plus `pactree -d 1` and
  `pactree -r -d 1`;
- orphan queueing from `pacman -Qtdq`;
- decision kinds: `keep`, `investigate`, `plan-remove`, `skip`;
- local SQLite state with JSON/Markdown export;
- JSON/Markdown export.

Qreep should not port the Rust terminal UI. The ratatui layout, CLI event loop,
and Rust keymap system are not the target. They were useful for proving the
workflow. Qreep should rebuild the workflow using Qreep's own module pattern.

## Qreep Ownership

This should be a top-level shell module:

```text
modules/triage/
```

It should not live under `modules/bar/features/`. The bar can expose a small
entry point later, but triage is a work surface, not a pill.

Current structure:

```text
modules/triage/
|-- Triage.qml               # Scope/controller: IPC, open state, mode, lazy frames, exit delay
|-- TriagePanel.qml          # frame: the full-screen page (layer qreep-triage)
|-- TriageWindow.qml         # frame: a normal window titled "Qreep Triage"
|-- TriageBody.qml           # what both frames show: counts, cards, footer, keys
|-- TriageService.qml        # helper calls, JSON parsing, filtering, selection
|-- TriageCard.qml           # one package row in the list
|-- TriageNeighbourhood.qml  # a package and its direct neighbours, drawn as curves
|-- TriagePill.qml           # the rounded buttons: filters, decisions, footer
|-- TriageTheme.qml          # sizes, type, colours, decision colours, timing
`-- README.md           # this file
```

Recommended IPC target:

```text
qreep-triage
```

Expected IPC:

```bash
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-triage toggle
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-triage showMe
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-triage hideMe
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-triage refresh
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-triage showUpdates
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-triage showPackage luajit
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-triage update
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-triage toggleMode   # page <-> window, remembered
```

## Helper Contract

Use a helper command for pacman calls and persistence. QML can run commands, but
it should not become the place where JSON files, command history, pacman parsing,
and decision writes all go to argue.

Helper source:

```text
tools/triagectl/
```

Installed command:

```text
triagectl
```

Suggested helper commands:

```bash
triagectl summary
triagectl packages updates
triagectl packages orphans
triagectl packages dependencies
triagectl packages explicit
triagectl packages total
triagectl orphans
triagectl queue-orphans
triagectl queue-explicit
triagectl why bash
triagectl decisions
triagectl events --limit 80
triagectl decide bash keep --note "Required by my shell setup"
triagectl export-json
triagectl export-md
```

`decide` only accepts names that are installed (`pacman -Qi`), in the repo sync
databases (`pacman -Si`), in the AUR (`paru -Si`), or that already have a review
item, so removed packages can still collect decisions. The AUR check is the only
network call and runs last; offline, an uninstalled AUR package is rejected
until the network comes back. Names are case-sensitive; `Miller` is rejected with a hint
pointing at `miller` instead of quietly becoming its own package.

All helper output intended for QML should be JSON. Human text can exist for
`--help`, but service calls should not need fragile string parsing.

Build/install through the repo installer:

```bash
scripts/install
```

That builds `tools/triagectl` in release mode and installs the stable helper name
to `~/.local/bin/triagectl`.

## Data Files

Use Qreep-owned paths:

```text
~/Data/sqlite/qreep/triage/triage.db
~/Data/sqlite/qreep/triage/exports/
~/.config/qreep/triage/note-presets.json
```

`triage.db` is the source of truth. The helper owns schema setup and writes.
QML should not open the database directly. It should call `triagectl` and parse
JSON stdout, because QML does not need a side hustle as a database client.

Initial tables:

- `command_events`: append-only command history with command id, provider, argv,
  timestamp, success state, exit code, risk, trigger, stdout, and stderr. Stdout
  is cleared after 30 days; the event itself stays.
- `review_items`: one row per queued package, keyed by package name.
- `decisions`: append-only package decisions with kind and optional note.

Exports are generated from SQLite into human-readable files under `exports/`.

## Package Commands

The initial provider set should stay boring:

```text
pacman -Qq             # all installed package names
pacman -Qqe            # explicitly installed packages
pacman -Qqd            # dependency-installed packages
pacman -Qtdq           # orphaned packages
pacman -Qi <package>   # package metadata and install reason
pactree -d 1 <pkg>     # direct dependencies
pactree -r -d 1 <pkg>  # direct reverse dependencies
checkupdates --nocolor # pending updates when available
pacman -Qu             # fallback pending update check
```

Every command result should become a structured event. Even failures are useful
state if they are explicit.

## UI Direction

A full-screen page in the journal's family (Backup, Doctor, QuestLog): the
wallpaper blurred under a scrim, the pieces arriving one after another through
`QreepEntrance`, and a 0.9 s way out. It used to be a `FloatingWindow`; it is a
layer now (`qreep-triage`, no Hyprland rule: the page blurs the wallpaper
itself), so Hyprland no longer tiles it.

Layout, top to bottom:

- five big light counts: updates, orphans, dependencies, explicit, installed.
  Each is a category: click it to list those packages. The active one is in the
  accent colour with a small mark under it; they count up as the page arrives;
- the status line (or the error, in red);
- left card: the category, decision pills with their counts, the filter field,
  and the list. A row is a decision dot (a ring while undecided), the name, its
  decision, and the versions for an update. One highlight glides between rows;
- right card: the chosen package's name in large light type, version and install
  reason, description and URL; then its direct neighbours, "needed by" on the
  left and "needs" on the right, each joined to it by a curve. Click a name to
  go there. Past seven names a side ends in "and N more": click it to open that
  side's whole list in columns (glibc has 971); "‹ back" or Escape returns. A
  dependency that nothing needs says so in amber;
- under that: the decision line (kind, date, note), History, the note field, and
  Keep / Investigate / Plan remove / Skip;
- footer: Refresh, Update (in the updates category), Command events, Export JSON,
  Export Markdown, the last command (click to copy), and the key hints.

Two frames, one body. `Ctrl+Enter` (or the ⤡ Window / ⤢ Full screen button in the
footer, or `qreep-triage toggleMode`) swaps the full-screen page for a normal
window titled "Qreep Triage" and back. The window has no wallpaper blur and no
Qreep entrances (Hyprland animates windows), and its cards fill it instead of the
page scaling to fit. The choice is remembered as `triage.mode` (`page` or
`window`) in `~/.config/qreep/settings.json`, so `toggle` opens whichever you used
last. The service keeps the category, filter, selection and note across a swap;
what the frame had opened (command events, a whole neighbour list, History)
starts closed. Adam's `windowrule-qreep-floating` already floats the title.

Looking closer is a button (or Enter), not automatic on selection. Each look runs
`triagectl why`, which records three command events, so walking the list with the
arrow keys would fill the history with noise.

Useful panel actions:

- refresh summary;
- start the configured Upchecker update command from the Updates view;
- queue orphans;
- inspect selected package;
- mark keep;
- mark investigate;
- mark plan-remove;
- mark skip;
- add note;
- export JSON;
- export Markdown.

Current panel behavior:

- opens through `qreep-triage` IPC;
- refreshes summary and decision data when shown;
- the top stats row filters real package lists in this order: Updates, Orphans,
  Deps, Explicit, Total;
- Updates rows show installed and available package versions when `checkupdates`
  reports them;
- the Updates view exposes an Update button wired to the same
  `UpcheckerService.update()` command path as the Upchecker panel;
- the decision row filters the active package list by All, None, Keep,
  Investigate, Plan Remove, and Skip;
- clicking a stats or decision filter clears the package search input, because
  stale text filters are how panels learn to annoy people;
- filters the active package list by package, source, and decision;
- shows the latest decision note in the package row preview and the decision
  panel;
- inspects the selected package through `triagectl why <pkg>`;
- records local decisions through `triagectl decide`, appending a new history
  entry instead of overwriting older notes;
- colors decision action buttons with the same keep, investigate, plan-remove,
  and skip model used by decision labels, and highlights the current one;
- provides a compact History toggle in the decision panel for the selected
  package's append-only decision history;
- clears package metadata and dependency details when selection moves to another
  package;
- until the package has been looked at, shows a "Look closer" button in its
  place, which runs the same path as Enter and double-click;
- makes direct dependency and direct reverse dependency rows clickable:
  selecting one switches to Total, All decisions, filters by that package name,
  selects it, and loads its package details;
- shows the latest command event in the bottom strip, including the exact argv
  that was executed, and copies that command to the clipboard with a notification
  when clicked;
- shows recent command events in place of the package card (Command events in
  the footer; Back or Escape returns), newest first, with click-to-copy rows;
- exports JSON and Markdown history from `triagectl`.

Keyboard behavior:

- `Escape` leaves the command events first, then closes;
- arrow keys move selection;
- typing filters;
- `Enter` looks closer at the selected package (`triagectl why`);
- `Ctrl+R` refreshes;
- `Ctrl+Enter` swaps the full-screen page and the window;
- decision keys are acceptable if the visible UI names them;
- destructive system actions do not exist in v1.

## Existing Qreep Upchecker

Qreep already has `modules/bar/features/upchecker/`.

That feature answers the quick bar question:

```text
are updates available?
```

Triage should answer a different question:

```text
what should I understand, decide, and document about package state?
```

Do not merge these too early. Current integration:

- `upchecker` can open Triage on Updates or focused to the selected package;
- `upchecker` shows the selected package's latest triage decision, timestamp,
  and note when one exists;
- Triage reuses Upchecker's configured update command from its Updates view;

Reasonable integration later:

- triage can reuse helper logic if a shared helper becomes worthwhile;
- dashboard or Aegis can show a small triage summary once the main panel exists.

Until duplication hurts, keep the boundary simple.

## Implementation Slices

### Slice 1: Module Plan

- Add this README under `modules/triage/`.
- Add a concise `AGENTS.md` note describing the module boundary and v1 safety
  rule.

### Slice 2: Helper

- Add `tools/triagectl` as a Rust helper.
- Store triage state in SQLite at `~/Data/sqlite/qreep/triage/triage.db`.
- Implement JSON commands: `summary`, `orphans`, `queue-orphans`, `why`,
  `decisions`, `decide`, `export-json`, and `export-md`.
- Add install wiring in `scripts/install`.
- Verify helper output before QML exists.

### Slice 3: QML Skeleton

- Add `Triage.qml` as the controller. Done.
- Add `TriageService.qml` for helper calls and JSON parsing. Done.
- Add `TriagePanel.qml` as a lazy large surface. Done.
- Add `TriageTheme.qml`. Done.
- Wire `modules/ModulesTheme.qml`, `theme/QreepTheme.qml`, and `shell.qml`. Done.
- Add IPC target `qreep-triage`. Done.

### Slice 4: First Useful Panel

- Show summary counts.
- Show package lists from the clicked stat category.
- Show selected package details.
- Support decision writes.
- Support category, decision, search filtering, and selected-index clamping.
- Show command errors clearly.

### Slice 5: Export and Integration

- Add export actions.
- Add Upchecker routes into Triage. Done.
- Add small dashboard/Aegis summary only if useful.

## Definition of Done for V1

- `triagectl summary` returns valid JSON.
- `triagectl packages <category>` returns valid JSON package lists.
- Update package rows include old/new version fields when the backend provides
  them.
- `triagectl why <pkg>` returns metadata plus direct dependencies and direct
  reverse dependencies.
- Qreep opens the triage window through IPC.
- The window lists packages for the active stat category.
- The window shows details for the selected package.
- Decisions persist across Qreep restarts.
- The module README documents commands, files, IPC, and safety limits.
- `AGENTS.md` records the module boundary.
- Focused `qmllint` passes for touched QML.
- `quickshell -c qreep --no-duplicate` still launches.

## Design Principle

Package maintenance should be explainable before it is executable.

That is the part worth carrying from `rusty-triage` into Qreep.
