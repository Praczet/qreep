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

## Other pages

Workspaces and Calendar are plain settings pages. Tab and Shift+Tab change page.

| Do | Mouse | Keyboard |
| --- | --- | --- |
| Select | click a row | Up, Down |
| Flip or adjust | the control | Space, Left, Right |
| Back to default | reset button | R |

The reset button only shows on a setting that is actually saved.

```bash
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-qyui showPage calendar
```

## Adding a setting

1. In the feature's theme file, read it through `qreep.config.bool`, `int` or
   `choice`, with the default right there.
2. Add a row in `QyuiCatalog.qml`, naming the key and the theme property.
3. Check that the consumer reacts when the value changes. A value read once at
   startup will look broken in the window.

Add settings by hand instead of generating them from the theme files. Nobody wants
1,500 sliders.

The shared controls are in `components/`: `QySwitch`, `QyButton`, `QySegmented`,
`QyStepper`. They take a `tokens` object for sizes and colours, which is `QyuiTheme`
for now.
