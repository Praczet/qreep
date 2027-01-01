# AGENTS.md

## Project identity

This repository is **Qreep**: a small Quickshell learning project that starts as a Waybar-like bar and may later grow into dashboard/popup/widget territory if nobody stops Adam in time.

Qreep is not trying to become a desktop environment, a framework, or a cathedral made of QML. It is a practical experiment: learn Quickshell, build useful pieces, keep the project understandable, and avoid turning every module into a mythological subsystem.

Current expected structure:

```text
qreep/
├── shell.qml
├── core/
├── components/
├── modules/
│   ├── bar/
│   ├── aegis/
│   ├── awake/
│   ├── bloom/
│   ├── bymyheart/
│   ├── bymymind/
│   ├── bymysoul/
│   ├── city/
│   ├── clipboard/
│   ├── dashboard/
│   ├── displays/
│   ├── doctor/
│   ├── expose/
│   ├── fastpassword/
│   ├── focus/
│   ├── hablo/
│   ├── kip/
│   ├── nightlight/
│   ├── notification/
│   ├── orbit/
│   ├── osd/
│   ├── places/
│   ├── polkit/
│   ├── prism/
│   ├── qookbook/
│   ├── questlog/
│   ├── qyui/
│   ├── record/
│   ├── resume/
│   ├── schedule/
│   ├── screenshot/
│   ├── sound/
│   ├── timer/
│   ├── triage/
│   └── wallpaper/
├── docs/
├── fixtures/
├── scripts/
├── tests/
├── theme/
├── tools/
└── events.json
```

Keep this structure boring. The name is weird enough.

Current direction:

```text
bar first, useful modules second, larger surfaces only when they earn the rent
```

Qreep is moving from "a bar that owns everything" toward "a bar that hosts small controls and routes into feature-owned surfaces." The bar should remain the daily visible shell piece. Larger things such as update panels, power panels, dashboards, wallpaper selection, and clipboard history should become feature-owned controllers/surfaces instead of turning `Bar.qml` into a storage unit with imports.

Top-level modules are allowed when the feature is not naturally owned by the bar. `modules/osd/` is the current example: it is a shell-level surface with IPC, so `shell.qml` hosts it directly and the bar does not pretend to be its parent just because the bar exists.

## Voice and documentation style

Use Adam's preferred tone:

- dry, practical, slightly sarcastic;
- helpful, not motivational-poster-shaped;
- clear enough for future tired Adam;
- honest about uncertainty;
- no corporate foam;
- no exaggerated praise like “excellent question”;
- no fake enthusiasm, no “magic”, no “seamless developer experience” unless mocking it.

Documentation may be witty, but it must remain useful. The joke is allowed to sit in the corner; it must not drive the architecture.

When writing project documentation:

- prefer short sections with concrete commands;
- explain why a command is used, especially system commands;
- use comments that help future maintenance, not comments that narrate the obvious;
- if using callouts, every callout must have a title;
- preserve Adam's voice in notes/reflections instead of polishing everything into generic README soup.

Good tone:

```text
This module is deliberately boring. That is a feature, not a cry for help.
```

Bad tone:

```text
This amazing module empowers a delightful shell experience.
```

No. Absolutely not. Put it back.

## General agent rules

Before changing files:

1. Read `AGENTS.md`.
2. Read `docs/ai/CURRENT.md` and `docs/ai/QUESTLOG.json`, and compare `git status` with both.
3. Inspect the relevant files.
4. Check the current tree and existing naming conventions.
5. Prefer the smallest change that solves the requested problem.
6. Do not invent architecture before there is pain that deserves architecture.

When working:

- keep edits focused;
- do not rewrite unrelated code;
- do not rename files casually;
- do not reformat entire files unless asked;
- do not silently change behavior outside the task;
- prefer boring, explicit code over clever QML origami;
- make assumptions visible when they matter;
- if something is uncertain, say so and leave a clear TODO or note.

If Adam asks for a plan, provide a useful plan. If Adam asks for code, provide code.

If Adam asks for both, do not spend three pages admiring the plan while the code dies of loneliness.

## Checkpoint and QuestLog

Same rules as in EOS. Past Adam is not available for questioning, so he leaves notes.

Before every meaningful step, update `docs/ai/CURRENT.md` with what will change,
why, how it will be verified, and the exact first action after an interruption.
Update it again after a finished step, a decision, a commit, an interruption, or a
blocking question. Keep it short: finished work belongs in the module README,
`docs/module-map.md`, and Git.

Every `CURRENT.md` update also updates `docs/ai/QUESTLOG.json` in the same change:
the quest, its steps, Now and Next, the actor (`claude`, `codex`, `mimo`, `adam`),
and commits. A new topic gets its own quest. Uncommitted work that neither file
explains becomes an `adam` quest. Rules and format: `docs/ai/QUESTLOG.md`. Run
`scripts/questlog-check` after every edit.

Both files are committed, so nothing private goes in. Personal notes stay in
`.ai/memories/`, which is not in Git.

## Documentation refresh and synchronization ledger

When Adam asks to refresh or synchronize `README.md` files and `AGENTS.md`:

1. Read `AGENTS.md` first, because apparently this file is load-bearing now.
2. Inspect the current source tree and the module entry points before editing docs.
3. Keep root `README.md` short. It is for people who want "what is this, how do I start, where do I look next" and then would like to leave.
4. Treat root `README.md` as the visual front door: personal intro, screenshots, short feature captions, useful startup commands, and enough structure that a visitor understands the shape of Qreep without reading a municipal archive.
5. For each visible feature shown in the README, prefer one honest sentence plus a screenshot/video over long explanation. Do not overclaim ownership; for example, the monitor-profile pill displays and controls Qreep's side of an existing Hyprland monitor-profile setup, while the real layout logic lives elsewhere.
6. Keep the longer root project map in `README_when_bored.md`. Put inventories, detailed IPC lists, layer-rule notes, theme maps, and other "future Adam has time today" material there.
7. Do not merge the short README and the bored README back into one hydra-shaped document during a routine docs refresh. If both need updates, update both for their different jobs.
8. Update every stale module README that exists for the touched/current modules.
9. Add missing module READMEs when the code has grown a real feature surface and the absence of docs is now just laziness wearing a hat.
10. Update this synchronization ledger in the same change.
11. If Adam explicitly asks for a memory note: project-specific memories belong in `.ai/memories/` in this repo (any agent CLI may read them); agent-global memories belong in the agent CLI's own dedicated memory location (`~/.vibe/`, `~/.codex/`, `~/.claude/`, and so on). Never write one agent's memory store into another agent's home, and do not edit generated memory registry files directly.

The hash below is the repo commit the docs were synchronized against. If docs are edited before a commit exists for the docs themselves, use current `HEAD` and the refresh date. Future Adam can survive this.

| File | Synced against | Sync date |
| --- | --- | --- |
| `AGENTS.md` | `0c55a71` | `2026-12-21` |
| `README.md` | `ec62c22` | `2026-12-31` |
| `README_when_bored.md` | `ec62c22` | `2026-12-31` |
| `docs/archive/README.md` | `865c8af` | `2026-10-23` |
| `docs/bar-ownership-map.md` | `ec62c22` | `2026-12-31` |
| `docs/feature-design-notes.md` | `30f81dd` | `2026-12-21` |
| `docs/module-map.md` | `ec62c22` | `2026-12-31` |
| `modules/record/README.md` | `0a0d60d` | `2026-11-06` |
| `modules/awake/README.md` | `7765957` | `2026-11-06` |
| `modules/aegis/README.md` | `1a769ca` | `2026-07-08` |
| `modules/bar/features/battery/README.md` | `1a769ca` | `2026-07-08` |
| `modules/bar/features/borg/README.md` | `0c95116` | `2026-11-06` |
| `modules/bar/features/city/README.md` | `f21f01d` | `2026-12-29` |
| `modules/bar/features/clock/README.md` | `865c8af` | `2026-10-23` |
| `modules/bar/features/language/README.md` | `ca1ce6e` | `2026-07-13` |
| `modules/bar/features/launcher/README.md` | `865c8af` | `2026-10-23` |
| `modules/bar/features/monitorprofile/README.md` | `1a769ca` | `2026-07-08` |
| `modules/bar/features/mpris/README.md` | `1a769ca` | `2026-07-08` |
| `modules/bar/features/network/README.md` | `3f15272` | `2026-10-08` |
| `modules/bar/features/potatofast/README.md` | `855e376` | `2026-07-10` |
| `modules/bar/features/power/README.md` | `865c8af` | `2026-10-23` |
| `modules/bar/features/timer/README.md` | `0176cf4` | `2026-07-13` |
| `modules/bar/features/tray/README.md` | `865c8af` | `2026-10-23` |
| `modules/bar/features/upchecker/README.md` | `9438e75` | `2026-07-20` |
| `modules/bar/features/vitals/README.md` | `0c55a71` | `2026-12-21` |
| `modules/bar/features/volume/README.md` | `7765957` | `2026-11-06` |
| `modules/bar/features/wayvibes/README.md` | `1b3c89f` | `2026-11-23` |
| `modules/bar/features/workspaces/README.md` | `f34d446` | `2026-12-21` |
| `modules/bloom/README.md` | `865c8af` | `2026-10-23` |
| `modules/bymyheart/README.md` | `87de223` | `2027-01-01` |
| `modules/bymymind/README.md` | `db1562a` | `2027-01-01` |
| `modules/bymysoul/README.md` | `4ee7fb1` | `2027-01-01` |
| `modules/city/README.md` | `f21f01d` | `2026-12-29` |
| `modules/clipboard/README.md` | `865c8af` | `2026-10-23` |
| `modules/dashboard/README.md` | `16e4636` | `2026-12-16` |
| `modules/dashboard/features/clock/README.md` | `1a769ca` | `2026-07-08` |
| `modules/dashboard/features/image/README.md` | `1a769ca` | `2026-07-08` |
| `modules/dashboard/features/weather/README.md` | `30f81dd` | `2026-12-21` |
| `modules/dashboard/features/wotd/README.md` | `1a769ca` | `2026-07-08` |
| `modules/doctor/README.md` | `d81343d` | `2026-12-21` |
| `modules/expose/README.md` | `a627541` | `2026-12-21` |
| `modules/fastpassword/README.md` | `ebceb11` | `2026-12-29` |
| `modules/focus/README.md` | `0c55a71` | `2026-12-21` |
| `modules/kip/README.md` | `ec62c22` | `2026-12-31` |
| `modules/nightlight/README.md` | `7a3d9b3` | `2026-11-06` |
| `modules/notification/README.md` | `0c55a71` | `2026-12-21` |
| `modules/orbit/README.md` | `7765957` | `2026-11-06` |
| `modules/osd/README.md` | `30f81dd` | `2026-12-21` |
| `modules/places/README.md` | `ec62c22` | `2026-12-31` |
| `modules/polkit/README.md` | `63f3bf5` | `2026-07-15` |
| `modules/prism/README.md` | `fcd38ff` | `2026-10-19` |
| `modules/qookbook/README.md` | `87de223` | `2027-01-01` |
| `modules/qyui/README.md` | `52fcacb` | `2026-11-04` |
| `modules/questlog/README.md` | `d1eb7fa` | `2026-12-21` |
| `modules/resume/README.md` | `ec62c22` | `2026-12-31` |
| `modules/schedule/README.md` | `9f36a5f` | `2026-11-06` |
| `modules/screenshot/README.md` | `865c8af` | `2026-10-23` |
| `modules/sound/README.md` | `7765957` | `2026-11-06` |
| `modules/timer/README.md` | `0176cf4` | `2026-07-13` |
| `modules/triage/README.md` | `30f81dd` | `2026-12-21` |
| `modules/wallpaper/README.md` | `b5b9bda` | `2026-10-19` |
| `tools/attention/README.md` | `0c55a71` | `2026-12-21` |
| `tools/jarvis/README.md` | `4481015` | `2026-10-15` |
| `tools/kip/README.md` | `ec62c22` | `2026-12-31` |

## Quickshell / QML rules

Qreep is a Quickshell project. Prefer QML-first solutions unless there is a good reason not to.

Use this project layout:

- `modules/` for top-level Qreep modules (for example: `bar`, `clipboard`, `dashboard`);
- `modules/bar/features/` for bar-owned pills, panels, services, and popups;
- `modules/osd/` for the shell-level OSD surface and IPC service;
- `components/` for reusable UI pieces;
- `theme/` for the public theme object, shared theme sections, and generated colors;
- `core/` for truly shared services/state once they actually exist.

Current bar feature folders:

```text
modules/bar/features/
├── awake/
├── battery/
├── borg/
├── city/
├── clock/
├── dnd/
├── launcher/
├── language/
├── monitorprofile/
├── mpris/
├── network/
├── nightlight/
├── power/
├── potatofast/
├── record/
├── thememode/
├── timer/
├── tray/
├── upchecker/
├── vitals/
├── volume/
├── wayvibes/
└── workspaces/
```

Feature folders may contain their own QML UI, popup/panel pieces, state/service objects, and local theme section files. Keep shared wrappers and shared surfaces out of feature folders unless the ownership is obvious. The goal is fewer scavenger hunts, not a tiny bureaucracy with imports.

Guidelines:

- `shell.qml` should stay small.
- Put shared visible shell surfaces in an owning module folder; introduce a `panels/` folder only when shared panel surfaces actually exist.
- Put feature-owned visible surfaces in their feature folder.
- Put reusable wrappers in `components/`.
- Keep feature-owned files together where possible.
- Keep the public theme entry point centralized in `theme/QreepTheme.qml`.
- Put feature-specific size/spacing/timing tokens in the matching feature theme.
- Avoid hardcoding colors once a theme object/file exists.
- Prefer readable property names over clever abbreviations.
- If a bar pill can be refreshed through IPC, make the pill acknowledge that refresh with a subtle animation. The user should know the command landed; the bar should not perform dinner theatre.
- Use PascalCase for QML component files, for example `QreepModule.qml`.
- Name each QML root object `root` followed by the file name in PascalCase. For example, use `id: rootBar` in `Bar.qml`, `id: rootClock` in `Clock.qml`, and `id: rootShell` in `shell.qml`.
- Use lowercase/kebab-case for command names and scripts, for example `qreep-bar`.

Do not add TypeScript, JavaScript, shell scripts, or generated files unless the task actually needs them. Qreep is already a learning project; it does not need a side quest disguised as tooling.

## Scope, Loader, and LazyLoader rules

Use this rule of thumb:

```text
Scope      = always-alive feature controller / brain
Loader     = create/destroy an Item-like visual piece when needed
LazyLoader = create/destroy heavier Quickshell objects, windows, or non-Item feature surfaces when needed
```

A `Scope` should not be used because it looks serious. It should be used when a feature needs an always-alive controller for state, IPC, shortcuts, services, or one or more lazy windows.

A `Loader` or `LazyLoader` should not be used because hiding things feels too simple. Use loading when creating the object early is wasteful, risky, or makes `Bar.qml` own too much.

Prefer normal `visible` toggling when:

- the object is small;
- it is tightly anchored to a bar item;
- it needs to preserve local state while hidden;
- destroying/recreating it would make the code harder for no real gain.

Prefer `Scope` plus `Loader`/`LazyLoader` when:

- the feature is a full panel/window/layer surface;
- the feature is rarely opened;
- the feature owns expensive UI such as image grids, long lists, previews, or async data;
- the feature needs IPC or shortcuts even when its window is closed;
- `Bar.qml` is starting to know too much and looking proud of it.

The bar itself should not be lazy-loaded. `shell.qml` does host it in an always-active `LazyLoader`, but only so it can be rebuilt when its output vanishes; it still starts with the shell. At least one real shell window must exist normally. Do not put every visible thing behind lazy loaders and then wonder why the desktop became philosophical.

## Feature controller pattern

For larger features, prefer this shape inside the owning module:

```text
modules/bar/features/name/        # when the feature is bar-owned
modules/name/                     # when the feature is shell-level
├── Name.qml          # Scope/controller: state, IPC, loader, service ownership
├── NameButton.qml    # small bar-facing button, if the feature has one
├── NamePanel.qml     # actual PanelWindow/PopupWindow/large surface
├── NameService.qml   # command/data/service logic, if needed
└── NameTheme.qml     # feature-local sizes, spacing, timing, tokens
```

`Name.qml` is the feature's public entry point. It may expose a small API such as:

```qml
readonly property alias service: service
property bool open: false
function toggle(): void { open = !open }
function refresh(): void { service.refresh() }
```

`Bar.qml` should consume that public API instead of reaching into panel internals. The bar is the shelf, not the entire warehouse.

For existing features, do not force this structure immediately. Apply it only when a feature is large enough to deserve it, or when refactoring toward the planned larger surfaces.

## Surgical split / refactoring rules

The next architectural evolution is a **clean surgical split**:

```text
Bar.qml stops being the owner of every creature organ.
Feature folders become small self-contained modules.
Large panels become lazy feature surfaces.
The bar becomes a host/router, not a storage unit with rounded corners.
```

This must be done in unit-sized refactors. No big-bang rewrite. No “while I was here”. No renaming festival.

When splitting a feature:

1. Write down the current behavior first.
2. Move one ownership boundary at a time.
3. Keep the public behavior unchanged.
4. Keep existing IPC names unless Adam explicitly asks to change them.
5. Keep existing Hyprland layer namespaces unless the split requires a new one.
6. Add or update only the smallest theme section needed.
7. Run the smallest useful validation.
8. Commit only when asked, and keep it as one logical unit.

A good split is boring in the diff and obvious in the tree.

Bad split:

```text
refactor everything, rename three folders, change styling, add dashboard skeleton, fix a typo, and somehow break Escape.
```

Good split:

```text
refactor(upchecker): move panel ownership behind feature controller
```

Done means:

- `quickshell -c qreep --no-duplicate` still launches;
- the old click/IPC behavior still works;
- only the intended files changed;
- the diff can be reviewed without summoning an archaeologist.

## Planned large features

The original design notes for Dashboard, Aegis, Wallpaper, Clipboard, Triage and
Expose are in [docs/feature-design-notes.md](docs/feature-design-notes.md). All of
them are built. Read the notes for the reasons, and the module READMEs for what is
true today. New large surfaces use the feature-controller pattern from the start.

## Refactor roadmap

Preferred next steps for the architectural split:

1. **Inventory current ownership in `Bar.qml`.** Done in `docs/bar-ownership-map.md`; keep it current or future Adam gets to cosplay as an archaeologist again.
2. **Split `Upchecker` first.** Done: `modules/bar/features/upchecker/Upchecker.qml` owns service and lazy panel wiring.
3. **Split `Power` second.** Done: `modules/bar/features/power/Power.qml` owns service and lazy panel wiring.
4. **Leave small anchored popups alone.** Calendar, MPRIS popup, network panel, and shared tooltips can stay visible-toggled until there is real pain.
5. **Create one large feature skeleton.** Dashboard exists as the first top-level surface; do not turn that into a framework audition unless the repetition earns it.

After the first split works, repeat the same pattern. Do not invent a generic feature framework until at least three features have repeated the same shape and the duplication is boring enough to deserve extraction.

## Shell commands and system commands

Adam works primarily on Arch Linux with Wayland/Hyprland.

When giving or adding commands:

- prefer Arch-friendly commands;
- explain what a command does and why when it is not obvious;
- avoid destructive commands unless explicitly requested;
- do not suggest deleting files without a review step;
- use `~/.local/bin` for personal helper scripts unless this project asks for project-local scripts.

For this project, common commands may include:

```bash
quickshell -c qreep
```

Use this to run the `qreep` Quickshell config from `~/.config/quickshell/qreep`.

```bash
quickshell -c qreep --no-duplicate
```

Use this when testing repeated launches and trying not to spawn a tiny panel colony.

If the exact command differs because of the installed Quickshell version, verify before changing docs.

## Git rules

### No co-author noise

Never add any of the following unless Adam explicitly asks:

```text
Co-authored-by:
Generated-by:
Created-by:
Signed-off-by:
AI-assisted
```

No bot signatures. No synthetic credit.

No “Claude helped.” No “ChatGPT helped.” No “Codex generated this.” The commit should look like Adam made the change because Adam owns the project.

### Unit commits

When Adam asks for **unit commits**, treat that as a strict workflow.

A unit commit means:

- one logical concern;
- one reason to exist;
- reviewable diff;
- no unrelated cleanup;
- no opportunistic formatting;
- no “while I was here” unless explicitly approved.

Before committing:

```bash
git status --short
```

Check what changed.

```bash
git diff
```

Review the actual patch.

If there are unrelated changes, do not stage them.

Use precise staging:

```bash
git add path/to/file
```

or, when useful:

```bash
git add -p
```

Use `git add -p` for splitting mixed changes into clean commits. It is mildly annoying, which is how you know it is probably doing something useful.

Recommended commit message style:

```text
type(scope): short imperative-ish summary
```

Examples:

```text
feat(bar): add centered clock module
style(theme): add qreep graphite tokens
refactor(modules): extract reusable module wrapper
docs(agents): document qreep workflow
fix(clock): avoid second-level refresh
```

Keep commit messages human and specific. Avoid generated-sounding sludge like:

```text
feat: enhance user experience with robust improvements
```

That says nothing, but with confidence. Dangerous combination.

### Commit only when asked

Do not create commits unless Adam explicitly asks for commits or the task specifically includes committing.

If asked to prepare commits:

1. inspect changes;
2. group them logically;
3. run relevant checks if available;
4. create one unit commit per group;
5. show the resulting commit list.

## Testing and validation

After code changes, run the smallest useful validation available.

```bash
scripts/check
```

It takes about 12 seconds and is read-only: QML syntax and missing types, script
syntax, the QuestLog, the tests in `tests/` and `tools/`, and whether the running shell loaded
the last save and answers on every IPC target. It never starts a second Qreep.

Use `/usr/lib/qt6/bin/qmllint` when linting by hand. The `qmllint` on `PATH` can be
the Qt 5 one, which fails on modern QML without saying why.

Put logic worth testing in a QML file without Quickshell imports, as
`modules/timer/TimerText.qml` does, so `qmltestrunner` can load it.

If validation cannot be run in the current environment, say that clearly. Do not pretend it passed. Future Adam has enough problems without imaginary green checks.

When reporting results, include:

- what changed;
- what was tested;
- what was not tested;
- any risk or follow-up.

## File creation rules

When creating scripts for Adam:

- include a header with description/comment/documentation tags;
- use explicit versioned filenames for downloadable scripts, for example `script-name_v0.0.1`;
- provide install commands that copy the versioned file to the stable command name in `~/.local/bin`.

For project docs, prefer simple Markdown. Avoid YAML front matter unless Adam asks for it.

For notes, Adam usually prefers Logseq-friendly page properties, but `AGENTS.md` should stay a normal repository instruction file.

## Naming rules

Project names may be weird. Internal structure should not be.

Preferred names:

```text
qreep
qreep-bar
qreep-dashboard
qreep-aegis
qreep-wallpaper
qreep-clipboard
qreep-launcher
qreep-powermenu
qreep-theme
```

Avoid typo-branded names unless Adam explicitly blesses the typo. `dashboard`, not `dashbaord`, unless the project has fully surrendered.

Use:

- lowercase/kebab-case for commands, scripts, and config names;
- PascalCase for QML components;
- descriptive names for modules;
- boring folder names.

Good:

```text
modules/bar/features/clock/Clock.qml
components/QreepModule.qml
modules/bar/Bar.qml
theme/QreepTheme.qml
```

Bad:

```text
modules/bar/features/clock/ChronoGoblinFinal.qml
components/NiceThingNew2.qml
modules/bar/BarButActuallyDashboard.qml
```

## UI and theme rules

Qreep should eventually fit Adam's Hyprland desktop:

- graphite/nord-ish base;
- subtle Unclaimed Bloom / Matugen accent;
- practical, readable UI;
- not overbright;
- not childish;
- no rainbow confetti unless something has genuinely exploded.

For now, hardcoded colors are acceptable in early learning versions. Once theme integration exists, new modules should use theme tokens instead of raw color literals.

Prefer:

```qml
color: theme.foreground
```

over:

```qml
color: "#d8dee9"
```

unless working inside the theme file itself.

Blurred panels use the layer namespace `qreep-blurred-<name>`. One Hyprland
rule in Adam's `windows.lua` matches `qreep-blurred-.*` with `blur = true` and
`ignore_alpha = 0.5`, so a new blurred panel needs no Hyprland edit. The
pattern must cover the whole name: Hyprland matches rules with RE2 FullMatch,
so `^qreep-blurred-` alone matches nothing. The contract: the card is more
than 50% opaque (0.75 is the usual), and anything
else on the layer is at most ~40% (fully transparent, or a dim backdrop), so
only the card blurs. A panel that needs other settings (a very see-through
card, `blur_popups`, a pop-in animation) keeps its own named rule instead.
Older surfaces still have their own rules; move them one at a time, not in a
renaming festival.

## Scope control

This project started with:

```text
bar → clock → colors → module wrapper → click action → real modules
```

That first phase is done enough to be dangerous. The current phase is:

```text
bar ownership map → feature controllers for large surfaces → one planned large feature → repeat only when boring
```

Do not jump straight to:

```text
state manager plugin framework IPC protocol theme compiler dashboard engine animation system small monarchy
```

Build the thing in visible, working slices.

Good first milestones:

```text
v0.0.1 - top bar with centered clock
v0.0.2 - reusable module styling and hover state
v0.0.3 - theme tokens loaded from one place
v0.0.4 - one practical module, such as updates or Borg status
v0.1.0 - usable enough to judge Waybar quietly
```

## Current state

What exists, module by module, with IPC targets and commands:
[docs/module-map.md](docs/module-map.md). Read the entry for a module before you
change it, then its README. When a module changes shape, update both. Do not
paste the inventory back in here; this file is loaded into every session.

Boundaries that hold in every session, whether or not you read the map:

- **Privacy:** clipboard history, KeePass entries, window previews and birthday
  notes are sensitive. No new persistence, indexing, previews or logging without
  Adam asking. Expose previews are never written to disk.
- **Triage** is read-only against the system: no `pacman -R`, `paru -R`, `sudo` or
  `pkexec`, and `plan-remove` decisions are not applied. QML never opens its
  database, only `triagectl` does. There is one update command path, in
  `UpcheckerService`.
- **Places and Orbit** only read.
- **Jarvis:** edit `tools/jarvis/`, never the installed copy. Its `--json` output is
  KIP's contract.
- **Notifications:** keep the input masks on the layer surfaces, and keep popup
  actions id-based. Object-based dismissal crashes.
- **Dashboard** is for life, Aegis is for the system. Their JSON configs stay
  separate. Every card holds every block type, so a block does work only while
  it is `visible`.
- **Weather** is fetched only by `core/WeatherService.qml`. Its snapshot file is a
  contract with Mox and the plants wallpaper, and holds no location.
- **Schedule** knows nothing about Mox. He takes part only through the gate file.
- **Displays** writes `displays.json`; `monitors.lua` applies it. No
  `hyprctl keyword monitor` from Qreep.
- **No bar button** for Clipboard, Expose or Wallpaper unless Adam asks.

Current pickup point:

- The Clipboard v1 shell module is done enough for now: IPC, search/filter, keyboard navigation, restore notifications, delete, pins, and image previews are implemented and documented in `modules/clipboard/README.md`.
- The Notification v1 shell module is implemented and documented in `modules/notification/README.md`: popups, notification center, grouping, per-group dismissal, app-specific cards for Color Picker and Hyprshot, action buttons, popup animations, and a test batch script.
- The Aegis v1 shell module replaces the old AGS Aegis package for the common path: standalone `qreep-aegis` overlay, sysinfo service, dashboard-style enter/leave motion, and independent `modules/dashboard/configs/aegis_dashboard.json` layout. Aegis uses normal dashboard `blocks`, not legacy AGS `widgets`. Keep the main dashboard and Aegis configs separate.
- Do not continue expanding Clipboard unless Adam asks. The remaining clipboard items are follow-ups, not the next default project direction.
- Persistence goes through `core/QreepConfig.qml` and only for settings someone actually chooses. Past Adam does not need a config file that explains a bug with confidence.

## Next-session priority

The bar/runtime stabilization pass is done (`e8c4c28 fix(bar): clean up current
bar wiring`, 2026-07-09), and so is the deliberate fullscreen Power layout
(`1456bf4 feat(power): improve fullscreen layout`). There is no default next
project. If Adam asks "what's next?", say so and offer the open items below
instead of inventing a roadmap with confidence.

Known open items, each its own unit:

1. Revisit MPRIS only if its panel/tooltip/service wiring keeps expanding.
2. Leave Clipboard alone unless a real issue appears. The follow-ups live in `modules/clipboard/README.md`.

Keep the ownership map current when ownership changes. It is only useful if it
tells the truth, which is apparently a demanding requirement.

## Communication with Adam

Adam likes direct explanations, practical examples, and dry honesty.

When responding:

- use concise explanations first;
- include commands when useful;
- explain commands when they matter;
- show file paths clearly;
- avoid hiding important details in vague prose;
- do not ask unnecessary clarification questions if a reasonable assumption can be made;
- mention risks before destructive actions;
- provide downloadable files when creating substantial scripts, docs, prompts, or notes.

If Adam writes messy English, understand the intent and answer the task.

A small English correction can be added separately if appropriate, but do not derail the technical answer into a grammar tribunal.

## Final reminder

Qreep should remain small enough that Adam can open it after three tired evenings and still understand what past Adam was thinking. Past Adam is not available for questioning. Plan accordingly.
