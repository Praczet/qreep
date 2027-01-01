# Qreep Current Checkpoint

## Purpose

This is the durable resume point for Qreep. Read it before reconstructing status from chat or the Git log. Before every
meaningful step, record what is about to change, why, how it will be verified, and the exact first action after an
interruption. Update it again after every finished step, commit, decision, interruption, or blocking question, and
update `QUESTLOG.json` in the same change ([QUESTLOG.md](QUESTLOG.md)).

Keep it short: what is in progress, what waits, what comes next. Finished work belongs in the module READMEs, `docs/module-map.md`, and the Git
history.

## Now

**IN PROGRESS, 2027-01-01: the diagram icon in By my mind** (QuestLog `diagrams`). By my soul itself is committed (`cd13e7e`, `15a8d0d`).
A `bymysoul` block on a map stays code, with a round icon where pictures have theirs; `i`, `Enter` or a click opens the diagram over the
soft page, as a picture opens.
- `tools/bymymind/bymymind` gives such a node its `diagram`, from `tools/bymysoul/soul_diagram.py`.
- The eye, drag, wheel and walking move from `ByMySoulBody.qml` to `components/QyDiagramStage.qml`; `components/QyDiagramView.qml` is the
  opened one. bymyheart can use the same later.
- Verify: `scripts/check`, a test that opens and closes it, maps without a diagram drawn as before, and pictures.
- Later, in this order: the `style` part, recipes, colours for `bymysoul` code in bymymind, bymyheart and nvim, picture export, the GUI.
After an interruption: `git status`, then `scripts/check`.

**DONE, 2027-01-01: By my mind** (QuestLog `bymymind-colours` `c2965f4`, `bymymind-beads` `8999c22`). `<!-- map: teal -->` colours a
branch and all below it; with numbers on, a branch ends under the circle. Details are in the module README.

**DONE, 2027-01-01: Bluetooth pairing that is saved** (QuestLog `bluetooth-pairing`, `7a50244`). Adam forgot a real speaker and
paired it again from Qreep: it works. Details are in the network README.

**DONE, 2027-01-01: status files** (QuestLog `status-tracking`; Adam asked for the EOS approach here and in wildpaper).
Added `docs/ai/CURRENT.md`, `QUESTLOG.json`, `QUESTLOG.md`, and `scripts/questlog-check`, which `scripts/check` now runs.
`AGENTS.md` has the rules. A local, untracked SessionStart hook in `.claude/settings.local.json` shows Now, Waiting and Next when a
Claude session starts. Adam: commit (2027-01-01). wildpaper is in Qreep's Places, so the quest journal
shows it.

## Waiting on Adam

Nothing.

## Next

There is no default next project. The open items are in `AGENTS.md` § Next-session priority.

## Paused

Both come from the local notes in `.ai/memories/` (November 2026) and were not checked again on 2027-01-01. Check them first.

- **q-hablo leftovers** (QuestLog `hablo-leftovers`, `next-hablo.md`): pronunciation from Wiktionary data, a timer for Mox's
  vitality, and headless tests on a throwaway database. "Continue hablo" means this.
- **Night light with Mox, the test end to end** (QuestLog `mox-night-light-test`, `next-mox-night-routine.md`, step 6). It
  changes the screen colour and the wallpaper, so tell Adam before running it.

## Uncommitted on purpose

- `theme/colors/UnclaimedBloomColors.qml`: the palette Unclaimed Bloom generates from the wallpaper. Not work, not a quest;
  never sweep it into a commit.

## Updated

2027-01-01 (Claude): `main` pushed up to `45a2460`. Before: first checkpoint, built from the Git log, `AGENTS.md`, and the local notes.
