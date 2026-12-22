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

## In the bar

The pill (`questlog`) shows the quest updated last, in any project, as a small piece of
the same path, after the project's Places ID. The step you are at stays in the middle; when it is finished the wave
glides on, and the pill says for six seconds what is next. The number
counts waiting quests, in a quiet colour, because they tend to wait for a while.

Hover shows every project with its own wave. Click opens the journal on that quest. Without an
active quest there is no pill.

## Arriving and leaving

Pieces are born one after another (rise, grow with a small overshoot, numbers count up, lines draw themselves) and leave in reverse, in about a second, so you can watch them go. While it leaves, clicks and keys already go to what is underneath. The timing is shared with the other full-screen pages in `components/QreepEntrance.qml`; the durations are `enterDuration` and `exitDuration` in the theme.

## Files

* `QuestLog.qml` - IPC, the watched files, the news about finished steps.
* `QuestLogButton.qml` - the pill. `QuestLogWave.qml` - the wave in it.
  `QuestLogTooltip.qml` - its tooltip, shown by the bar's `SharedTooltip`.
* `QuestLogJournal.qml` - the page. `QuestLogCard.qml` - a project.
  `QuestLogTrail.qml` - the path.
* `QuestLogNumbers.qml` - order, totals, news, and the shape of path and wave, tested by
  `tests/tst_questlog_numbers.qml`.
* `QuestLogSource.qml` - reads and checks one project's file, and watches it.
* `QuestLogTheme.qml` - sizes and colours.

The file is the first of `docs/ai/QUESTLOG.json`, `questlog.json` and `QUESTLOG.json`;
the format is in [docs/questlog.md](../../docs/questlog.md). A file that does not parse is
named at the bottom of the page. Files are read again only when they change, and never
written. A project without one is looked at again every 5 minutes, and when the journal
opens.
