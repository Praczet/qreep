# Feature design notes

Written before these features existed, kept for the reasoning. The module READMEs
say what is true now; where the two disagree, the README wins. Moved out of
`AGENTS.md` on 2026-12-21.

Qreep may grow larger optional surfaces. These should use the feature-controller pattern from the start.

## Dashboard / Aegis

Working names:

```text
qreep-dashboard
qreep-aegis
```

Use **Aegis**, not `Ageis`, unless Adam deliberately chooses the typo because the typo won the naming knife fight.

Purpose:

- `Dashboard` is the general overview surface.
- `Aegis` is the system-info / system-health / guardian variation of the dashboard.

Possible structure:

```text
modules/dashboard/
├── Dashboard.qml
├── DashboardButton.qml
├── DashboardPanel.qml
├── DashboardService.qml
└── DashboardTheme.qml

modules/aegis/
├── Aegis.qml

modules/dashboard/configs/
├── main_dashboard.json
└── aegis_dashboard.json

modules/dashboard/features/aegis/
├── AegisBlock.qml
├── AegisService.qml
└── AegisTheme.qml
```

Do not start by building a dashboard framework. Start with one useful view: system state, updates, backup status, media, monitor profile, or whatever makes the desktop feel less like a pile of unrelated goblins.

If `Aegis` is only a dashboard page, keep it inside `modules/dashboard/`. If it grows its own identity, IPC, service, or panel behavior, split it into `modules/aegis/`. Do not split because the folder tree looked lonely.

## Wallpaper selector

Working name:

```text
qreep-wallpaper
```

Purpose:

- browse wallpapers;
- preview wallpaper metadata;
- apply wallpaper/theme actions;
- eventually cooperate with Unclaimed Bloom / Matugen without pretending a wallpaper grid is a small tooltip.

Built: `modules/wallpaper/` exists, has no bar button, and is described in
`modules/wallpaper/README.md` and under Current state. The plan below stayed
true, which is rarer than it should be.

This is a strong `Scope + LazyLoader` candidate. Image grids, thumbnails, filesystem watchers, and previews should not be created at bar startup unless future Adam has been bad and needs consequences.

## Clipboard manager

Working name:

```text
qreep-clipboard
```

Goal: a Pano-like clipboard manager, but Qreep-shaped instead of “let us invent GNOME Shell in a trench coat”.

This is a top-level shell module, not a bar feature. It is opened by IPC
and the Hyprland binding `SUPER+SHIFT+V`; do not add a bar button unless
Adam explicitly asks. The clipboard is a work surface, not another tiny object
trying to live in the right slot.

Current structure:

```text
modules/clipboard/
├── Clipboard.qml          # Scope/controller: IPC, open state, lazy panel
├── ClipboardPanel.qml     # PanelWindow UI, keyboard handling, grid/search
├── ClipboardService.qml   # clipvault calls, parsing, filtering, actions
├── ClipboardCard.qml      # one card/entry preview
├── ClipboardTheme.qml     # placement, sizes, spacing, colors, timing
└── README.md              # backend commands, IPC, keyboard model
```

Backend:

- use `clipvault`;
- do not invent QML clipboard persistence;
- use `clipvault list` for recent entries;
- use `clipvault get | wl-copy` to restore entries;
- use `clipvault delete` for deletion when available;
- keep the AGS-inspired pinned JSON idea at `~/.local/share/clipvault/pinned.json`;
- pinned entries sort first, but v1 must not try to solve clipvault pruning.

Pinned caveat:

Adam has seen `clipvault` prune old starred entries. Do not solve that in v1 by
quietly building a second clipboard database. Later options include backing up
pinned content outside clipvault, re-inserting missing pinned entries, or
separating “visual star” from “durable pin”. That is privacy-sensitive and
should be designed deliberately, not improvised because a star icon looked
lonely.

Panel behavior:

- default placement is bottom overlay;
- make placement theme-ready from the start, for example `position: "bottom"`;
- only bottom placement needs to work in v1;
- `shell.qml` hosts the module like dashboard and OSD;
- no bar button;
- Escape closes;
- outside click closes;
- refresh entries when shown.

IPC:

```bash
quickshell ipc call qreep-clipboard toggle
quickshell ipc call qreep-clipboard showMe
quickshell ipc call qreep-clipboard hideMe
quickshell ipc call qreep-clipboard refresh
```

Keyboard-first behavior is required:

- panel opens with search focused;
- typing filters immediately;
- `Down` moves focus from search into cards;
- arrow keys navigate cards;
- `Enter` restores the selected card and closes the panel;
- `Escape` closes the panel;
- `Ctrl+S` or `Alt+S` toggles star on the selected card;
- `Shift+Delete` deletes the selected card;
- printable typing while cards are focused returns focus to search and appends the typed character;
- after filtering, the selected index must remain valid or fall back to the first result.

Use a `GridView` for v1. Cards matter visually, and `GridView` gives current
index plus keyboard movement without hand-rolling a navigation system because
apparently we enjoy taxes.

Visual/content scope:

- card grid inspired by the AGS screenshot, not a one-to-one port;
- search is visible at the top for v1, with type-to-search overlay as a later improvement if it feels better;
- support text, code, color, and image cards first;
- image previews are exported to a runtime temp directory from `clipvault get`; do not turn that into a second clipboard store.
- keep the UI calm and graphite-ish like the rest of Qreep.

Current implementation:

- `Clipboard.qml` is the `Scope`/controller with IPC, open state, `ClipboardService`, and lazy `ClipboardPanel`.
- `ClipboardTheme.qml` is exposed through `modules/ModulesTheme.qml` and `theme/QreepTheme.qml`.
- `shell.qml` hosts `Clipboard` directly.
- `ClipboardService.qml` handles `clipvault list`, pinned JSON, filtering, selected index, image preview export, restore notifications, delete, and star/unstar actions.
- `ClipboardPanel.qml` is a bottom overlay `PanelWindow` with search, pins filter, outside-click close, and a keyboard-navigable `GridView`.
- `ClipboardCard.qml` renders text, code, color previews, and image previews.
- `modules/clipboard/README.md` documents IPC and backend requirements.

Next clipboard work:

1. Watch image preview cost with large screenshot history.
2. Decide whether pins should become durable content later, as a deliberate privacy-sensitive design.
3. Consider a type-to-search overlay if the visible search row starts feeling too chunky.

Minimum useful scope:

- list recent text entries;
- search/filter entries;
- paste selected entry;
- clear selected entry if the backend supports it;
- star/unstar entries using the pinned JSON;
- show image previews from runtime temp files exported out of `clipvault`.

Privacy rule: clipboard history is sensitive. Do not add persistence, indexing, previews, or logging beyond the existing backend behavior unless Adam explicitly asks for it. The clipboard does not need to become a diary with paste support.

## Package triage

Working names:

```text
qreep-triage
triagectl
```

Purpose:

- inspect Arch package state before doing anything destructive;
- queue orphaned packages for human review;
- explain why a package exists with package metadata, direct dependencies, and
  direct reverse dependencies;
- record decisions such as `keep`, `investigate`, `plan-remove`, and `skip`;
- keep command events and decisions queryable/exportable for later evidence.

This is a top-level shell module, not a bar feature. Upchecker answers "are
updates available?" from the bar. Triage answers "what should I understand,
decide, and document about package state?" Do not merge them early just because
both can say the word package.

Upchecker and Triage are connected at the controller level:

- Upchecker can show triage decision badges, open Triage on Updates, and open
  Triage focused to a selected package.
- Triage can reuse `UpcheckerService.update()` from its Updates view.
- Keep one update command path. Duplicating the terminal + `update-btw` launch in Triage is
  how future Adam gets two buttons with different opinions.

V1 safety rule:

```text
read system package state, write only Qreep triage state, remove nothing
```

The helper command is `triagectl`, not `qreep-triage`. Keep `qreep-triage` for
the eventual Quickshell IPC target. The helper lives in `tools/triagectl/`, is a
small Rust CLI, stores state in SQLite at `~/Data/sqlite/qreep/triage/triage.db`,
and prints JSON for QML-facing commands. QML must not open the SQLite database
directly.

Initial helper commands:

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

Not allowed in v1:

- `pacman -R`;
- `paru -R`;
- `sudo`;
- `pkexec`;
- applying `plan-remove` decisions;
- hiding command failures behind friendly-looking UI text.

If package removal ever lands, it needs a separate design pass with command
preview, confirmation, logging, and a bright line between planning and doing.

## Expose / window overview

Working name:

```text
qreep-expose
```

Purpose:

- show a full-screen Expose-style overview;
- make current-workspace windows the primary, large preview targets;
- show other workspaces as smaller grouped clusters;
- focus a window by click, `Enter`, or arrow-key selection;
- later support type-to-search over class/title/app/workspace.

This is a top-level shell module, not a bar feature. It should be opened by IPC
and a Hyprland binding such as `SUPER+TAB`. Do not add a bar button unless Adam
explicitly asks. Expose is a work surface, not another tiny pill looking for a
chair.

Expected structure:

```text
modules/expose/
├── Expose.qml
├── ExposePanel.qml
├── ExposeService.qml
├── ExposeClientCard.qml
├── ExposeWorkspaceCluster.qml
├── ExposeTheme.qml
└── README.md
```

Use the existing shell-level pattern:

- `Expose.qml` is the `Scope`/controller with IPC, open state, service, and
  lazy panel.
- `ExposePanel.qml` is the full-screen overlay.
- `ExposeService.qml` owns Hyprland client/workspace data, grouping, selection,
  and focus dispatch.
- `shell.qml` hosts `Expose` directly, like Clipboard, Dashboard, and OSD.

IPC:

```bash
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-expose toggle
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-expose showMe
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-expose hideMe
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-expose refresh
```

V1 behavior:

- full-screen `PanelWindow` overlay, `WlrLayer.Overlay`, exclusive zone `0`;
- refresh clients when shown;
- current workspace windows render as large cards;
- other workspaces render as smaller clusters;
- current workspace cards prefer live `ScreencopyView` previews sourced from
  `ToplevelManager.toplevels`;
- if a Wayland `Toplevel` cannot be matched safely, current workspace cards
  fall back to runtime `grim -T <stableId>` thumbnails under
  `~/.cache/qreep/expose/`;
- click focuses the selected application/window and closes Expose;
- arrow keys move selection;
- `Enter` focuses the selected window and closes Expose;
- `Escape` closes;
- printable typing reveals search and filters by app label, class, title, and
  workspace name.
- opening motion morphs current-workspace previews from the real window rect
  into the final card preview area, with push/settle scale and offset tokens owned by
  `ExposeTheme.qml`.

Preview strategy:

1. Keep `hyprctl clients -j` as the reliable metadata
   and focus path because it gives geometry, class, floating state, workspace
   id/name, address, and `stableId`.
2. Use `ToplevelManager.toplevels` for actual live preview capture, because
   `ScreencopyView.captureSource` accepts a Wayland `Toplevel` directly.
3. Match Hyprland clients to Toplevels conservatively by title/app id. If the
   match is ambiguous, use the fallback instead of showing the wrong window with
   confidence. That would be worse than an icon, and more smug.
4. Use `grim -T <stableId>` as the fallback, never `grim -g` rectangle captures
   and never the Hyprland window address.
5. Store any generated thumbnails under `~/.cache/qreep/expose/`; do not create
   durable preview storage.

Layout direction:

- avoid making the overview a strict grid unless reality forces it;
- use a weighted layout where current workspace cards get the dominant area;
- group other workspaces into compact cards with mini client tiles/icons;
- keep enough geometry/ordering in the service for spatial navigation.

Keyboard navigation should be spatial, not spreadsheet-shaped:

```text
selected card center + direction -> nearest selectable card in that direction
```

Later search:

- printable typing opens/focuses a search field;
- filter by app label, class, title, and workspace name;
- keep selected index valid after filtering or fall back to the first result;
- `Escape` clears search first, then closes if search is already empty.

First useful unit:

```text
feat(expose): add window overview module
```

Acceptance criteria:

- `qreep-expose toggle` opens/closes;
- current workspace windows are big cards;
- other workspaces are compact clusters;
- click and `Enter` focus windows;
- arrow navigation works;
- `Escape` closes;
- `qmllint modules/expose/*.qml` passes.
