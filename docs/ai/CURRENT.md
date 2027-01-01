# Qreep Current Checkpoint

## Purpose

This is the durable resume point for Qreep. Read it before reconstructing status from chat or the Git log. Before every
meaningful step, record what is about to change, why, how it will be verified, and the exact first action after an
interruption. Update it again after every finished step, commit, decision, interruption, or blocking question, and
update `QUESTLOG.json` in the same change ([QUESTLOG.md](QUESTLOG.md)).

Keep it short: what is in progress, what waits, what comes next. Finished work belongs in the module READMEs, `docs/module-map.md`, and the Git
history.

## Now

**DONE, 2027-01-01: books that are read again** (QuestLog `books-again`, `6b53dd9`). `history::` has every date with its medium, `finished::` the last one;
`Ctrl+R` on the shelf starts a finished book again. Details are in the Platen README.

**IN PROGRESS, 2027-01-01: Qookbook, recipes in Qreep** (QuestLog `qookbook`). The importer is committed (`f7f7f85`, `4eb33a7`, `3404cbc`). Adam: GWS, build the page.
- The page is committed (`67ed6cd`).
- Committed: a recipe can be pasted, as a link, a file or its text (`7fec74c`); the week of meals on the Logseq page `Meals` (`dd8874e`).
- Committed: "How was it?" (`8803543`), every dish of a meal (`9c5bdad`), saving drafts and the commands (`f7dd14c`), guides, dragging and keys on show (`fe57021`),
  round photos (`6d5a7a0`), an icon (`b91cb6d`). Adam's own config has `qreep-qookbook.desktop` and a planet in `orbit/qreep.json`.
- Committed (`1bdc0fa`): the shopping list, `Ctrl+L`, for the days on show, kept on the Logseq page `Shopping`. Never make a real print in a test.
- Being written (Adam, 2027-01-01, GWS): an interview for a recipe that is written down nowhere, `Ctrl+T`. `tools/qookbook/recipe_talk.py` asks, `modules/qookbook/QookbookTalk.qml`
  shows the talk, and the draft is made by what makes one from a pasted text. First action after an interruption: `git status`, then the newest of those files.
- Adam, 2027-01-01: a cooking week starts on a day of his choice, Saturday for now, and every second week is his (the next one from 2 January 2027), the other is his partner's.
  Settings `qookbook.weekStart` and `qookbook.myWeek`, both set in his `settings.json`. All other calendars stay on Monday.
- Verify: `tools/qookbook/test_qookbook.py`, a QML test of the body, pictures drawn off-screen, `scripts/check`. After an interruption: `git status`, then the newest file in `modules/qookbook/`.

**DONE, 2027-01-01: tasks in both, and a journal page** (QuestLog `bymy-tasks`; `db1562a`, `87de223`). `tools/common/logseq.py` reads tasks for both, `components/QyTask.qml`
draws the ring, and By my heart shows a page from the journal folder (`bymyheart.journal`) as a day.

**DONE, 2027-01-01: `t`, a table of contents in all three** (QuestLog `bymy-toc`; `6e7bd52`, `d6b1d4c`, `4ee7fb1`). `t` opens, arrows choose, `Enter` goes there, `t` or
`Esc` goes back. By my heart: the wave stands up and becomes a rail line with the
headings as stations. By my mind: the same map with only the headings. By my soul: a graph
of the graphs, each box with its diagram in small. Adam put the `style` part of By my soul aside for it.

**DONE, 2027-01-01: dotted links and numbers in By my mind** (`97c98af`, `bbc0bdf`, `4e483b4`). `<!-- map: ~> Branch I "text" -->` and `g`; `:1.1.2`.
In zen a dotted line only starts, and fades. Details are in the module README.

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

The shopping list: shop with it, print once, and point the phone at the code.
Three overwritten book dates: Magus Reborn 3 and 4, The Burning White; were they real? Later, when he wants to talk: `bymysoul` code in the colours of its lanes.

## Next

The `style` part of By my soul (QuestLog `diagrams`), when Adam says go. Otherwise there is no default next project. The open items are in `AGENTS.md` § Next-session priority.

## Paused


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
