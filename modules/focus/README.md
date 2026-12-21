# Focus

`qreep-focus`: a countdown that keeps popups quiet while it runs. For the hour in
which Slack may have opinions, but you may not have to know them.

It owns almost nothing. The timer owns the clock (so the pill, pause and a restart
work as usual), and the notification service owns the quiet, with `focus` as a third
holder next to you and a recording.

* Popups wait. Critical ones still show, and everything lands in the center.
* When the quiet ends, one card says how many waited and from which apps.
* Pausing the timer lifts the quiet. A forgotten pause must not eat your messages.
* Ending focus never switches off a Do Not Disturb you turned on yourself. The
  card then waits until that one ends too.
* Mox stays home, except for errors and calendar reminders.
* It replaces a running timer, as every timer start does. KIP says so first.

It does not keep the screen awake: walking away should still lock it. Use
`qreep-awake` for that.

## Use

`/timer focus 50m EOS` in KIP, or:

```bash
quickshell -c qreep ipc call qreep-focus start 50m "EOS"
quickshell -c qreep ipc call qreep-focus stop
quickshell -c qreep ipc call qreep-focus state
```

The label may be empty (`""`), but IPC wants it there. `state` is JSON: `active`,
`label`, `remainingSeconds`. Mox reads `active`.
