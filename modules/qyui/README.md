# QyUI

The settings window. It owns no settings: every switch goes through the service
that already owned the thing, and ends up in `~/.config/qreep/settings.json`. A
change here, a change over IPC, and a hand edit are the same change, and all three
show up here straight away.

```bash
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-qyui toggle
```

No keybind is set by Qreep. KIP has it under `/qreep`.

Hyprland needs the window title in its floating rule, or this opens tiled:

```lua
match = { title = "^Qreep (Prism|Wallpaper|QyUI)$" },
```

## Window or full screen

`Ctrl+Enter` (or the link at the bottom of the menu) swaps the window for a
full-screen page in Triage's style: the wallpaper blurred, the cards on it. The choice
is `qyui.mode` in `settings.json`; the window is the default. Over IPC it is
`qreep-qyui toggleMode`. A click beside the page closes it, and opening a file from it
closes it too, or the editor would open underneath.

The page covers the bar, so use the window to watch the bar change.

`QyuiBody.qml` is the content; `QyuiWindow.qml` and `QyuiPanel.qml` are the frames.

## Bar page

The bar is the preview: changes land on it immediately, with no Apply button.

| Do | Mouse | Keyboard |
| --- | --- | --- |
| Select | click a card | arrows |
| Move | drag a card | Shift+arrows |
| Show or hide | the dot, or "On the bar" below | Space |
| Pin (full-size in collapsed mode) | "Pinned" below | P |
| Close | | Escape |

- **Start mode** is what the bar starts in, and it also switches now. A temporary
  `qreep-bar setMode` shows as "running X for now".
- **Launcher and power** have no switches. They can move, but they are the way in
  and the way out.
- **The dot** is filled when the pill is on the bar, grey when it is on but waiting
  for its moment (a timer pill with no timer), and a ring when it is hidden. The card
  at the bottom says which, in words, for the selected pill.
- **Vitals** indicators are in that card when Vitals is selected.
- **The highlight** is one shape (`components/QyGlide.qml`) that glides to the selected row and
  stretches on the way. The menu and the settings pages use the same one.

If `settings.json` stops being valid JSON, a banner says so and nothing saves until
it is fixed.

## Other pages

Workspaces, Calendar, Wayvibes and KIP are plain settings pages. Tab and Shift+Tab change page.

| Do | Mouse | Keyboard |
| --- | --- | --- |
| Select | click a row | Up, Down |
| Flip or adjust | the control | Space, Left, Right |
| Back to default | reset button | R |

The reset button only shows on a setting that is actually saved.

```bash
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-qyui showPage calendar
```

## Schedule page

Edits `~/.config/qreep/schedule.json`, not `settings.json`, through the Schedule
module (`updateTask`, `addTask`, `removeTask`), which checks every change before it
writes. A refused change shows in the banner and leaves the file alone. The file is
rewritten in its hand-written shape: short actions on one line, long ones broken.

Per task: on/off switch, time, gate timeout, and the three actions. An action is
`exec` or `ipc` plus its argv as a JSON array, edited as text. Enter or leaving the
field saves it if it is a non-empty list of strings (a red border means it is
not); Escape puts it back. An empty Before or After slot shows Add, which asks exec
or ipc first. Do cannot be removed. Run now really runs the task; Allow opens a
waiting gate; Delete asks twice. New task wants an id, a time and a Do.

```bash
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-qyui showPage schedule
```

## Adding a setting

1. In the feature's theme file, read it through `qreep.config.bool`, `int` or
   `choice`, with the default right there.
2. Add a row in `QyuiCatalog.qml`, naming the key and the theme property. Row
   types are `bool`, `int` (stepper), `slider` (the same whole number on a track,
   for wide ranges, with an optional `unit`) and `choice`.
3. Check that the consumer reacts when the value changes. A value read once at
   startup will look broken in the window.

Add settings by hand instead of generating them from the theme files. Nobody wants
1,500 sliders.

The shared controls are in `components/`: `QySwitch`, `QyButton`, `QySegmented`,
`QyStepper`, `QySlider`, `QyTextField`. They take a `tokens` object for sizes and
colours. Displays, Backup, Borg and others pass `QyuiTheme` (`theme.modules.qyui`);
the settings window has its own, `QyuiLook` (`theme.modules.qyuiLook`), so restyling
it leaves them alone. `QySlider` reports `moved` while dragging
and `committed` on release; save only the second.
