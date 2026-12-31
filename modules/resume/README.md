# Resume

`qreep-resume`: "Where was I?". A page in the journal's style: a card for each of the
three projects you touched last, side by side on a thread that runs back in time
(newest on the left), and what each one waits for: a Claude session, the current quest,
uncommitted files, unpushed commits, your last commit. Under them, one card with your
newest open todos. Errors that Qreep has a report for stand on top.

At work only the projects of the `Work` group in `places.json` are shown. "At work" means
Hyprland's monitor profile is `work` or `work-lid`, so the office monitor decides, not the
clock. The laptop alone counts as not at work. The todo card is the same everywhere:
a Logseq `TODO` does not say whether it is work.

## Use

**Where was I?** in KIP's Qreep list, or:

```bash
quickshell -c qreep ipc call qreep-resume toggle
quickshell -c qreep ipc call qreep-resume greet
```

←→, ↑↓ or Tab choose, first the projects, then the todos. Enter or a click opens the
project in Places, or the todo's page in Logseq. A todo that names a Markdown file (a link,
`[ten tasks](file:///home/adam/a.md)`, or just the path) shows the file's name and opens
By my mind's "Open with" list for it; the task in Logseq is on that list too. Esc closes. The
next thing to do stands in larger type on each card; a Claude session that waits for
you makes the card's dot breathe amber.

It greets you by itself when you unlock a screen that was locked for 5 minutes or
more (`ResumeTheme.lockedMinutes`, 0 for every time), and after 45 minutes away without
a lock (`awayMinutes`). `greet` shows that version without the wait. It says how long you were away
and leaves after 90 seconds, on Esc, or on a click beside the cards. It covers the screen
like the page does, so it takes the keyboard too. The break is measured by the clock,
because the laptop suspends halfway through it.

Qreep does not watch the lock itself. Adam's `~/.config/hypr/scripts/lock.sh` runs
`hyprlock` and then calls `qreep-resume unlocked <seconds>`; hypridle's `lock_cmd` and
`SUPER+L` both use that script. A `hyprlock` started any other way greets nobody.

## Todos with a day

A `TODO` with `SCHEDULED: <2027-01-04 Mon>` or a `DEADLINE` hangs on the line at the top of
the card: late ones first (red), then today's (amber), then the coming seven days (faint).
Four fit, and today and late go before the coming ones. One that starts later than that is
not shown yet. Set the day in Logseq (`/scheduled`, `/deadline`) or with
`kip todo "..." --on monday`.

The bar pill (`resume`) is the same line in small, with a badge: how many todos are for
today or late, red when one is late. Without a badge nothing is due. Hover names them, a
click opens the page.

On the day you also get one notification, at the task's time or at 8:00 without one, with
a button that opens the page. If the machine was off, it comes when you are back, up to a
week late. A new date may take two minutes to be noticed. To see what would be told now:

```bash
python3 tools/resume/reminders.py --dry-run
```

## Where the answer comes from

`tools/resume/resume.py`, run each time the card opens. It reads and never writes
(only the reminders remember which todo ids and dates you were told about, without the
text, in `~/.local/state/qreep/todo-reminders.json`):

| What | From |
| --- | --- |
| which projects | `~/.config/qreep/places.json`. Not in there, not on the card. |
| last touched | your newest commit, or the newest file with uncommitted changes |
| quest | the project's QuestLog: the active quest updated last, and its current step |
| Claude | `sessions/*.json` in `~/.claude` and `~/.claude-private`: name and state, not the conversation |
| todos | `tools/kip/kip list todo --json`: the ones with a day, then newest journal first, then pages, five at most |
| at work | `$XDG_RUNTIME_DIR/hypr-monitor-profile-qreep.json`, written by `hypr/modules/monitors.lua` |
| errors | `$XDG_RUNTIME_DIR/qreep/attention/` |

Nothing records what you do, so there is nothing to leak or clean up. The price:
reading code without changing it leaves no trace, and the card will not know.

Files the theme rewrites (`UnclaimedBloom*`, `matugen.*`) do not count, or every new
wallpaper would look like work on Qreep.

## Files

* `Resume.qml` - IPC, the break, running the helper.
* `ResumePanel.qml` - the page.
* `ResumeCard.qml` - one project.
* `ResumeTodos.qml` - the todo card.
* `ResumeLine.qml` - the line in it, with the todos that have a day.
* `ResumeButton.qml`, `ResumeStrand.qml`, `ResumeTooltip.qml` - the bar pill, its thread, its tooltip.
* `TodoReminder.qml` - the notification on a todo's day; `tools/resume/reminders.py` decides.
* `ResumeThread.qml` - the thread through the cards' dots.
* `ResumeText.qml` - the wording, tested in `tests/tst_resume_text.qml`.
* `ResumeTheme.qml` - sizes, colours, times.
