# QuestLog bar pill design

Status: written 2026-11-23, and not built this way. The pill that exists is a wave, not
text, has no settings of its own, and lives with the journal: see
`modules/questlog/README.md`. Kept for the reasoning.

## Purpose

Add a compact bar pill that shows the current development quest from one of
Qreep's configured projects. EOS and Chronos are the first intended sources.
Both keep a version 1 `docs/ai/QUESTLOG.json` with the same useful contract:
quests, steps, actors, statuses, and UTC update timestamps.

The pill is a glanceable status, not a second project dashboard. Places already
owns the cockpit-shaped version of this problem. The bar gets one useful line
and a tooltip; it does not get a municipal archive with rounded corners.

## Decisions

1. The feature is bar-owned and lives under
   `modules/bar/features/questlog/`.
2. The project catalog comes from Places. Do not create another list of project
   paths in `settings.json`.
3. The pill stores only the Places project IDs it should track and an optional
   display preference.
4. QuestLog files are read-only. Qreep never repairs, rewrites, or validates by
   changing them.
5. Each tracked project gets its own watched file. Refresh happens when the file
   changes, not by polling every few seconds like a nervous pigeon.
6. The first useful version has a pill and tooltip. A project-switching popup is
   later work and must earn its existence.

## Existing boundaries to preserve

Places already reads projects from `~/.config/qreep/places.json`, discovers
`docs/ai/QUESTLOG.json`, `questlog.json`, or `QUESTLOG.json`, and shows QuestLog
details for its selected project. Its project list is therefore the natural
source of project identity, name, path, icon, and enabled state.

The pill must not depend on the Places panel being open or on a project being
selected there. Its small service should receive the Places project catalog and
create watchers only for the project IDs selected for the pill.

This division avoids two bad outcomes:

- duplicating project names and paths in `places.json` and `settings.json`;
- making the bar open or refresh the full Places cockpit just to read two small
  JSON files.

## What "current quest" means

For each project:

1. Keep quests whose status is `active`.
2. Sort them by `updatedAt`, newest first.
3. The first one is that project's main quest.
4. Its `active` step is **Now**. If there is no active step, a `blocked` step is
   **Now**.
5. The first `todo` step after Now is **Next**.
6. If there is no active or blocked step, the first `todo` step is Next.

This follows the EOS and Chronos QuestLog documentation. EOS currently has many
quests marked active, so choosing the first array entry would be confidently
wrong.

Across projects, the default display mode is **Automatic**: show the project
whose main quest has the newest `updatedAt`. Ties follow the configured tracked
project order. Later, QyUI may let Adam focus one project instead.

The pill must never rotate projects on a timer. Text that keeps moving in a bar
quickly becomes furniture.

## Pill presentation

Preferred normal form:

```text
EOS  Timetable kickoff  8/9
```

The three parts are:

- a short project label or project icon;
- the quest title, elided at a theme-owned maximum width;
- completed steps over total steps.

Do not put the full step summary in the bar. Quest and step text may be long by
design, while the bar is still expected to contain other objects.

Suggested state treatment:

| State | Treatment |
| --- | --- |
| Active step | Normal accent |
| Blocked step | Warning/amber accent |
| Next step only | Subdued accent |
| No active quest | Muted `No active quest` state |
| Missing or invalid source | Error accent, useful tooltip |

When a valid file change updates the displayed quest, use a short crossfade or
pulse. The command landed; no dinner theatre is required.

### Tooltip

The tooltip carries the detail that does not belong in the bar:

```text
EOS
Timetable kickoff

Next: A-2 entries and TTP import
8 of 9 steps done · Claude
Updated 12 minutes ago

Chronos
Next: Build the walking skeleton
```

Show the selected project's title, Now, Next, actor, progress, and relative
update age first. Other tracked projects may follow as compact one-line
summaries. Source errors belong here too, named by project.

## Interaction

### First version

- Hover shows the tooltip.
- The pill has no large panel.
- The normal bar layout, hide/show, pin, and collapsed-mode behaviour apply in
  the same way as other runtime pills.

### Possible later popup

A left click may eventually open a small anchored selector:

```text
Automatic                              ✓

EOS       Timetable kickoff           8/9
Chronos   Project foundation          1/2
```

Selecting a project focuses it; selecting Automatic returns to newest-update
selection. Build this only if switching from the bar proves useful. QyUI remains
the durable configuration surface.

## Configuration model

Places remains the source of project metadata. Qreep settings keep only pill
preferences, for example:

```json
{
    "bar": {
        "questlog": {
            "projectIds": ["eos", "chronos"],
            "selectedProject": "auto"
        }
    }
}
```

Rules:

- `projectIds` contains stable Places project IDs in display/tie-break order.
- `selectedProject` is `auto` or one of those IDs.
- Unknown, disabled, or removed Places IDs are ignored and reported in QyUI.
- An explicit empty list means the feature tracks nothing. It must not silently
  repopulate itself after Adam removed everything on purpose.
- A project without a supported QuestLog file stays in the configuration and
  reports `QuestLog not found`; creating the file later should make it live
  without another configuration change.

## QyUI design

QuestLog needs a specialised QyUI page rather than generic boolean and integer
rows. It manages a project relationship, not a slider pretending to be one.

Suggested page:

```text
Quest projects

[on] EOS
     ~/Development/work/projects/eos
     QuestLog found · 12 active quests
     [Focus] [Stop tracking]

[on] Chronos
     ~/Development/work/projects/chronos
     QuestLog found · 1 active quest
     [Focus] [Stop tracking]

[ Add project ]
```

The wording and actions must keep two concepts separate:

- **Stop tracking** removes the ID from the pill configuration. The project
  remains in Places.
- **Add project** adds a project to the shared Places catalog, then optionally
  tracks it in the pill.
- Deleting a project from Places is a separate, more consequential action and
  is not required for this feature.

Places currently treats `places.json` as read-only. A future Add project action
therefore needs a small accepted Places config-writing API with validation and
last-good-state handling. QyUI should call that owner API; it should not edit
`places.json` behind Places' back.

Adding a project should:

1. accept or choose a project directory;
2. derive a stable ID and suggest the directory name as its label;
3. reject duplicate IDs and paths;
4. add the project to a selected Places group;
5. check the supported QuestLog filenames;
6. optionally add its ID to the pill's tracked list.

## Proposed feature ownership

The first implementation probably needs:

```text
modules/bar/features/questlog/
├── QuestLogButton.qml
├── QuestLogService.qml
├── QuestLogTheme.qml
└── README.md
```

Add `QuestLogPopup.qml` only if the later selector is accepted.

### `QuestLogService.qml`

Owns:

- the tracked project IDs and display preference;
- reconciliation with the live Places project catalog;
- one watched `FileView` per tracked project;
- parsing and normalising the common version 1 subset;
- project main-quest selection;
- global Automatic selection;
- Now, Next, progress, error, and tooltip models.

It should expose a small public model to the button and QyUI. Bar code should
not know the QuestLog schema.

### `QuestLogButton.qml`

Owns only:

- compact rendering;
- elision;
- state colours;
- tooltip presentation;
- the subtle update acknowledgement.

### Places

Places continues to own project identity and project configuration. Its existing
selected-project QuestLog card remains independent. Shared parsing may be
extracted later only if the two consumers genuinely repeat enough logic; do not
start this feature by building a QuestLog framework.

## File watching and refresh behaviour

Use the existing QML-first dynamic `FileView` pattern:

- create a watched view for every tracked, enabled project;
- destroy it when the project is no longer tracked;
- reload on file change;
- rebuild only that project's normalised state;
- recalculate the selected display after a successful update;
- keep the last valid snapshot when a later read or parse fails;
- record the new error alongside that snapshot so the tooltip is honest.

The watcher should accept the same filename order as Places:

1. `docs/ai/QUESTLOG.json`
2. `questlog.json`
3. `QUESTLOG.json`

File discovery needs reconsideration when a missing file appears after startup.
A low-frequency directory/file existence check, an explicit IPC refresh, or a
watchable candidate strategy are all acceptable. Polling every QuestLog's
contents is not.

## Parsing boundary

Qreep consumes the shared version 1 fields it needs:

- top level: `version`, `updatedAt`, `updatedBy`, `quests`;
- quest: `id`, `title`, `status`, `actor`, `note`, `updatedAt`, `steps`;
- step: `title`, `summary`, `status`, `actor`, `commit`.

Requirements:

- accept only `version: 1`;
- require arrays where arrays are consumed;
- treat unknown statuses or invalid required fields as a source problem;
- never execute project validators merely to render the pill;
- never claim that a readable QuestLog proves the worktree or commits match it.

EOS and Chronos validators remain authoritative. Qreep is a display client, not
a third QuestLog standards committee.

## Privacy and safety

- Read only the configured QuestLog files.
- Do not read `CURRENT.md`, linked `doc` files, Git state, or arbitrary project
  content for this pill.
- Do not log QuestLog content.
- Do not persist a second copy of quest data.
- Do not write to a project's QuestLog.
- A broken project must not break other project watchers or the bar.
- QyUI removing a tracked project must never remove files or remove the project
  from Places.

## Suggested implementation slices

### Slice 1: reader and pill

- Consume projects from Places.
- Track EOS and Chronos IDs.
- Watch and parse both QuestLogs.
- Implement Automatic selection.
- Render the compact pill and tooltip.
- Show useful independent source errors.

### Slice 2: normal bar integration

- Add `questlog` to bar layout, visibility, pinning, and QyUI's Bar page.
- Add theme-owned width, timing, and state-colour tokens.
- Verify normal, reserved, overlay, and collapsed modes.

### Slice 3: QyUI tracking page

- List Places projects and their QuestLog state.
- Track and stop tracking projects.
- Select Automatic or one focused project.
- Preserve an intentional empty tracked list.

### Slice 4: QyUI project creation

- Add the accepted Places config-writing API.
- Add and validate a project through its owner.
- Optionally track it immediately.

### Slice 5: optional pill popup

- Add only after daily use shows that switching from the bar is worthwhile.

## Acceptance criteria for the first useful version

- EOS and Chronos QuestLogs can be watched at the same time.
- Saving either file updates the pill without restarting Qreep.
- The most recently updated active quest is selected per project.
- Automatic mode selects the newest project main quest.
- The pill shows project, elided quest title, and completed/total steps.
- The tooltip shows Now, Next, actor, age, and per-project errors.
- A malformed update preserves the last valid display and reports the error.
- One missing or broken project does not affect another.
- The feature never writes project data.
- Hiding the pill follows normal bar behaviour; its watcher lifecycle is an
  explicit decision during implementation rather than an accidental side
  effect of visibility.

## Questions to answer during implementation

1. Should watchers remain alive while the pill is hidden? The cost is tiny and
   live QyUI state benefits from it, so **yes** is the current recommendation.
2. Should the project label use Places' icon, a short text label, or both?
   Decide after seeing EOS and Chronos in the real bar.
3. Should a project focused in the later popup be temporary until restart, or
   saved? Current recommendation: save it, with Automatic always easy to restore.
4. Does Quickshell's file watcher notice atomic replacement consistently for
   these files? Verify it with both repositories before trusting static review.
5. When all tracked projects are unavailable, should the pill remain as an error
   indicator or disappear? Current recommendation: remain visible when enabled;
   invisible failure is not useful status.
