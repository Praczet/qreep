# Theme mode pill

A moon for a dark desktop, a sun for a light one. Qreep does not theme anything
here: it asks Unclaimed Bloom's `spore mode` to switch, and shows what spore
says.

| Gesture | Does |
| --- | --- |
| Left click | `spore mode toggle`: dark ↔ light, same pair |
| Right click | Popup: the switch, and the light/dark pairs (pick one to keep the mode, change the pair) |

A **pair** is two Unclaimed Bloom compositions that name each other:
`"mode": "dark", "counterpart": "<light one>"` and the reverse. `spore mode
pairs` lists them; the popup shows the shared tail of the names
(`ripening`) and the two palettes under it.

## Why the switch runs detached

Every switch replants the whole desktop (about a minute), and planting rewrites
`theme/colors/UnclaimedBloomColors.qml` inside this repo. Quickshell reloads on
that, and a `Process` child would die with the old shell, halfway through the
plant. So the service starts `spore mode …` in a systemd user unit of its own
(`qreep-mode-<time>`) and follows progress through
`~/.cache/unclaimed-bloom/state.json`, like the Bloom OSD.

That file also reports wildpaper's runs, so the pill breathes whenever the
desktop replants, not only after a click. That is information, not a bug.

```bash
journalctl --user -u 'qreep-mode-*'   # what the last switch did
```

## IPC

```bash
quickshell -c qreep ipc call qreep-thememode toggle
quickshell -c qreep ipc call qreep-thememode dark
quickshell -c qreep ipc call qreep-thememode light
quickshell -c qreep ipc call qreep-thememode state
quickshell -c qreep ipc call qreep-thememode togglePopup
quickshell -c qreep ipc call qreep-thememode refresh
```

## Files

```text
ThemeModeService.qml   spore mode pairs --json, state.json, detached switch, IPC
ThemeModeButton.qml    the glyph, breathing while busy, pulse on change
ThemeModeTooltip.qml   hover card: the pair as dark and light tiles, the target breathing mid-switch
ThemeModePopup.qml     switch + pair list
ThemeModeTheme.qml     glyphs, colours, sizes, the spore path
```
