# QuestLog

Floating previews for the enabled projects in Places. Open the picker and click
each project you want to show. Click it again or use the card's × to close it.
Drag a card by its header. Qreep saves its monitor and coordinates per Places
project ID and clamps the card to the available screen on reopening.

```bash
quickshell -c qreep ipc call qreep-questlog toggle
quickshell -c qreep ipc call qreep-questlog showProject eos
quickshell -c qreep ipc call qreep-questlog hideProject eos
quickshell -c qreep ipc call qreep-questlog hideMe
```

`showProject` takes the ID from `~/.config/qreep/places.json`. `hideMe` closes
the picker and all previews. For a Hyprland shortcut, bind an unused key to the
`toggle` command.

Use the header controls to switch between **Strip**, **Overview**, and
**Details**. Strip is 94 px tall and shows progress and the current or next
step. Overview shows the progress ring, a step summary, the quest note, and
status counts. Details adds the next step and expandable quest and step lists.
The translucent surfaces follow Qreep's active palette.
When an active quest's current step becomes blocked, the card pulses briefly
and keeps a warning visible. The v1 contract uses the same status for a human
decision and an external prerequisite.

While a card is open it watches the supported QuestLog paths, in order:
`docs/ai/QUESTLOG.json`, `questlog.json`, `QUESTLOG.json`. If all paths are
missing it periodically retries discovery. A read or parse error keeps the last
good snapshot visible with an error message. See the
[QuestLog contract](../../docs/questlog.md).

The cards use the Wayland overlay layer and pass pointer input through outside
their bounds. Other overlay surfaces share the same layer and their stacking
order is compositor-managed. Only position settings are saved, in
`~/.config/quickshell/qreep-questlog.ini`.
