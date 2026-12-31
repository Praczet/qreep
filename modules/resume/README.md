# Resume

`qreep-resume`: "Where was I?". A page in the journal's style: a card for each of the
three projects you touched last, side by side on a thread that runs back in time
(newest on the left), and what each one waits for: a Claude session, the current quest,
uncommitted files, unpushed commits, your last commit. Errors that Qreep has a
report for stand on top.

At work only the projects of the `Work` group in `places.json` are shown. "At work" means
Hyprland's monitor profile is `work` or `work-lid`, so the office monitor decides, not the
clock. The laptop alone counts as not at work.

## Use

**Where was I?** in KIP's Qreep list, or:

```bash
quickshell -c qreep ipc call qreep-resume toggle
quickshell -c qreep ipc call qreep-resume greet
```

←→, ↑↓ or Tab choose, Enter or a click opens the project in Places, Esc closes. The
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

## Where the answer comes from

`tools/resume/resume.py`, run each time the card opens. It reads and never writes:

| What | From |
| --- | --- |
| which projects | `~/.config/qreep/places.json`. Not in there, not on the card. |
| last touched | your newest commit, or the newest file with uncommitted changes |
| quest | the project's QuestLog: the active quest updated last, and its current step |
| Claude | `sessions/*.json` in `~/.claude` and `~/.claude-private`: name and state, not the conversation |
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
* `ResumeThread.qml` - the thread through the cards' dots.
* `ResumeText.qml` - the wording, tested in `tests/tst_resume_text.qml`.
* `ResumeTheme.qml` - sizes, colours, times.
