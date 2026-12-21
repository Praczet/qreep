# Expose

`qreep-expose` (`SUPER+Tab`): a map of all workspaces, for the window that is open
somewhere and will not say where.

Every workspace is a small copy of its screen: your wallpaper, and each window in its
real place with a real preview. Opening it shrinks the desktop into its spot on the map;
choosing something grows that workspace back to full size.

## Use

* Type: windows that do not match fade out. Nothing moves, so the map stays a map.
* Arrow keys or Tab choose, the mouse too.
* `Enter` or a click goes to the window. A click on the wallpaper goes to the workspace.
* `Shift+Enter` brings the window to the workspace you are on.
* `Escape` clears the search, then closes.

It opens with the previously used window chosen, so `SUPER+Tab`, `Enter` switches back
and forth.

Windows that like to hide:

* **Minimized** (`SUPER+M`) and **Scratchpad** (`SUPER+S`) are on the map like any other
  workspace, while they hold something.
* Tabs of one group are drawn side by side, not on top of each other.
* A window outside the screen, for example after a monitor went away, is drawn at the
  nearest edge with a warning-coloured border. `Shift+Enter` brings it here and centres it.

```bash
quickshell -c qreep ipc call qreep-expose toggle
```

Also `showMe`, `hideMe` and `refresh`.

## Files

* `Expose.qml` - IPC, open state, and what happens after the zoom.
* `ExposePanel.qml` - the map: zoom, search box, caption, keys.
* `ExposeWorkspace.qml` - one workspace. `ExposeWindow.qml` - one window.
* `ExposeMap.qml` - the geometry, tested by `tests/tst_expose_map.qml`.
* `ExposeService.qml` - windows, icons, previews and Hyprland commands. KIP's `/win` uses
  it too.
* `ExposeTheme.qml` - sizes, colours, `zoomDuration`.

## Notes

Windows and monitors come from `hyprctl -j`, asked on every open. The previews are
`ScreencopyView`, matched by window address. One frame each; only the chosen window is
live. They exist in memory while the map is open and are never written to disk.

On the way out the workspace switches underneath the map while the map zooms into it.
The window gets its focus only after the panel is gone, because the panel holds the
keyboard until then.

No dragging windows around and no closing them here. That is a window manager, and there
already is one.
