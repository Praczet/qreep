# Qreep Current Checkpoint

## Purpose

This is the durable resume point for Qreep. Read it before reconstructing status from chat or the Git log. Before every
meaningful step, record what is about to change, why, how it will be verified, and the exact first action after an
interruption. Update it again after every finished step, commit, decision, interruption, or blocking question, and
update `QUESTLOG.json` in the same change ([QUESTLOG.md](QUESTLOG.md)).

Keep it short: what is in progress, what waits, what comes next. Finished work belongs in the module READMEs, `docs/module-map.md`, and the Git
history.

## Now

**TALKING, 2027-01-01: diagrams, and recipes on top of them** (QuestLog `diagrams`). No code before Adam says so.
Agreed: a diagram is text first, a GUI comes later; it runs left to right. Proposed, not decided: a small language with Mermaid's
basic shapes and lanes, Graphviz only for the positions, Qreep draws; the GUI writes places back into the text, so the text stays
the only source. A recipe page (`type:: recipe`) is then a list of ingredients and one diagram for preparing and cooking. A throwaway
sketch of a goulash is in `.ai/previews/diagrams/` (not in Git). After an interruption: show it and go on talking.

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

| What | Why it waits |
| --- | --- |
| Talk the diagrams through | The look of the sketch, the language, and where a diagram lives |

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
