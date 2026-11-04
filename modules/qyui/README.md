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

## Bar page

The bar is the preview: changes land on it immediately, with no Apply button.

| Do | Mouse | Keyboard |
| --- | --- | --- |
| Select | click a card | arrows |
| Move | drag a card | Shift+arrows |
| Show or hide | switch | Space |
| Pin (full-size in collapsed mode) | pin button | P |
| Close | | Escape |

- **Start mode** is what the bar starts in, and it also switches now. A temporary
  `qreep-bar setMode` shows as "running X for now".
- **Launcher and power** have no switches. They can move, but they are the way in
  and the way out.
- **A note under a card** means it is enabled but not on the bar right now, like a
  timer pill with no timer.
- **Vitals** indicators are in the detail pane when its card is selected.

If `settings.json` stops being valid JSON, a banner says so and nothing saves until
it is fixed.

## Adding a page

There is one page, so there is no page switcher yet. Add one with the second page,
and add settings by hand instead of generating them from the theme files. Nobody
wants 1,500 sliders.

The shared controls are in `components/`: `QySwitch`, `QyButton`, `QySegmented`.
They take a `tokens` object for sizes and colours, which is `QyuiTheme` for now.
