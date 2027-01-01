# Qreep Current Checkpoint

## Purpose

This is the durable resume point for Qreep. Read it before reconstructing status from chat or the Git log. Before every
meaningful step, record what is about to change, why, how it will be verified, and the exact first action after an
interruption. Update it again after every finished step, commit, decision, interruption, or blocking question, and
update `QUESTLOG.json` in the same change ([QUESTLOG.md](QUESTLOG.md)).

Keep it short: what is in progress, what waits, what comes next. Finished work belongs in the module READMEs, `docs/module-map.md`, and the Git
history.

## Now

**IN PROGRESS, 2027-01-01: dotted links in By my mind** (QuestLog `bymymind-branch-text`). `<!-- map: ~> Branch I "text" -->` on any branch.
- The line shows only while you stand on one of its ends, and the rest dims. Otherwise both ends have a small mark. A key goes to the other end.
- A folded end: the line goes to the nearest branch you can see, and going there unfolds it. A name that is not there is told at the bottom.
- Verify: `scripts/check`, pictures, and maps without links drawn exactly as before.
After an interruption: `git status`, then `scripts/check`.

**DONE, 2027-01-01: text on the branches of By my mind** (`6ec4a90`). `<!-- map: "This is text" -->`. Details are in the module README.

**DONE, 2027-01-01: By my heart** (QuestLog `bymyheart-tables` and `diagrams`; `02250b1`, `638b44e`, `e9a8681`, `b1e0597`). Panes that are
always there, code in one piece, real tables, and the diagram icon. Details are in the module README.

**DONE, 2027-01-01: By my soul, and its icon in By my mind** (QuestLog `diagrams`; `cd13e7e`, `15a8d0d`, `36d1fd7`, `5ecfb84`). Diagrams from
`bymysoul` code blocks, on their own page and opened from a map. The language and the files are in `modules/bymysoul/README.md`.
- Adam's rules: the bare minimum of text must already look awesome; his word on places wins, no Graphviz; no glass on glass.
- Next, in this order: the `style` part, recipes, colours for `bymysoul` code in bymymind, bymyheart and nvim, picture export, the GUI.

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

The `style` part of By my soul (QuestLog `diagrams`), when Adam says go. Otherwise there is no default next project. The open items are in `AGENTS.md` § Next-session priority.

## Paused

- **Numbers to move fast in By my mind** (QuestLog `bymymind-number-keys`; Adam, 2027-01-01: talk about it later). Press the number of a
  topic, go there. To decide: topics above 9, whether the beads (`o`) must be on, and what a number does deeper in the map.

The next two come from the local notes in `.ai/memories/` (November 2026) and were not checked again on 2027-01-01. Check them first.

- **q-hablo leftovers** (QuestLog `hablo-leftovers`, `next-hablo.md`): pronunciation from Wiktionary data, a timer for Mox's
  vitality, and headless tests on a throwaway database. "Continue hablo" means this.
- **Night light with Mox, the test end to end** (QuestLog `mox-night-light-test`, `next-mox-night-routine.md`, step 6). It
  changes the screen colour and the wallpaper, so tell Adam before running it.

## Uncommitted on purpose

- `theme/colors/UnclaimedBloomColors.qml`: the palette Unclaimed Bloom generates from the wallpaper. Not work, not a quest;
  never sweep it into a commit.

## Updated

2027-01-01 (Claude): `main` pushed up to `45a2460`. Before: first checkpoint, built from the Git log, `AGENTS.md`, and the local notes.
