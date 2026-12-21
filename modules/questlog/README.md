# QuestLog

`qreep-questlog`: the quest journal. Every Places project with an active quest, on one
page, with as little text as it can get away with.

```bash
quickshell -c qreep ipc call qreep-questlog toggle
```

KIP has it as **Quest journal**. ←→ or Tab changes the project, ↑↓ or the wheel the
quest, Enter or a click opens the project in Places, Esc closes.

* **On top:** quests that wait, active quests, and quests finished in the last 7 days.
* **The big card:** one quest, its steps as a path, and the step you are at. Green is
  done, the glowing dot is now, amber waits for someone.
* **The small cards:** how many steps of all active quests are done.

Waiting quests come first, then the ones updated last. A quest at 100% that is still
listed was never closed in its QuestLog.

## Files

* `QuestLog.qml` - IPC and the loader.
* `QuestLogJournal.qml` - the page. `QuestLogCard.qml` - a project.
  `QuestLogTrail.qml` - the path.
* `QuestLogNumbers.qml` - order, totals and the path's shape, tested by
  `tests/tst_questlog_numbers.qml`.
* `QuestLogSource.qml` - reads and checks one project's file, and watches it.
* `QuestLogTheme.qml` - sizes and colours.

The file is the first of `docs/ai/QUESTLOG.json`, `questlog.json` and `QUESTLOG.json`;
the format is in [docs/questlog.md](../../docs/questlog.md). A file that does not parse is
named at the bottom of the page. Files are read only while the journal is open, and
never written.
