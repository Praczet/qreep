# Workspaces Feature

## What It Does

Shows Hyprland workspaces in the left bar slot. It starts with the basics:
active and occupied workspaces, optional empty workspaces, named workspaces
(`vite`, `dev`) after the numbers, special workspaces, click-to-switch, scroll-to-step, and hover tooltips with window
lists. Each visible workspace also shows grouped application icons in the pill;
multiple clients from the same app get one icon with a small count badge.

This is still the useful slice. Tiny app badges are allowed. Full client
previews can stay outside, where they belong for now.

## Files

* `Workspaces.qml` - visible bar module.
* `WorkspaceClients.qml` - clickable window list popup.
* `WorkspaceTooltip.qml` - the hover card: the workspace's windows drawn where they
  are on its monitor, to scale, with app icons and the last-used one lit, then
  listed most recent first (web apps by their title, not as "Default"). Geometry
  only, never a picture of a window. No Quickshell imports; icons come in through
  `iconSource`. Attention alerts still show above it, from the shared tooltip.
* `WorkspaceService.qml` - Hyprland queries, workspace model, and dispatch.
* `WorkspaceSignals.qml` - which workspace wants attention, and why. No Quickshell
  imports, so `tests/tst_workspace_signals.qml` can test it.
* `WorkspacesTheme.qml` - display options, spacing, opacity, and refresh timing.

## Where To Change Things

Show empty/named/special workspaces, the numbered range, window indicators and the
summary length are in QyUI's Workspaces page, saved under `bar.workspaces` in
`settings.json`. The rest of the display policy is in `WorkspacesTheme.qml`:

```qml
readonly property bool useHyprlandEvents: true
readonly property real hoverOpacity: 1
readonly property real hoverScale: 1.18
readonly property real inactiveBackgroundOpacity: 0.18
readonly property real emptyBackgroundOpacity: 0.08
readonly property real hoverBackgroundOpacity: 0.36
readonly property real specialActiveBackgroundOpacity: 0.18
readonly property real specialActiveBorderOpacity: 0.9
readonly property int specialActiveBorderWidth: 2
readonly property real appIconColorization: 1
readonly property real appIconBrightness: 0.9
readonly property real appIconContrast: 0
readonly property color activeAppIconColor: qreep.surface
readonly property color inactiveAppIconColor: qreep.on_surface
```

Fix app icons that Hyprland reports under unhelpful classes in
`WorkspaceService.qml`:

```qml
property var appIconAliases: ({
    "zen": "app.zen_browser.zen",
    "chrome-hnpfjngllnobngcgfapefoaidbinmjnm-default": "whatsapp-symbolic",
    "whatsapp web": "whatsapp-symbolic"
})
```

Use the lower-case client label or class as the key and the icon theme name as
the value. Get the client class with:

```bash
hyprctl clients -j
```

Get the icon name from the matching desktop file:

```bash
rg '^(Name|StartupWMClass|Icon)=' ~/.local/share/applications /usr/share/applications
```

Yes, this is a small alias table. It is still less silly than building a
desktop-file indexer because one Chrome app wanted a fake mustache.

The service listens to Quickshell's Hyprland event stream and refreshes after
structural workspace/window events. Focus-only events are ignored. Window-title
changes use a separate trailing client refresh so animated terminal titles do
not turn four `hyprctl` queries into a 10 Hz hobby. It still keeps a slow poll as
a fallback, because event streams are reliable right up to the moment they are
not.

The refresh path uses:

```bash
hyprctl workspaces -j
hyprctl activeworkspace -j
hyprctl clients -j
hyprctl monitors -j
```

Named workspaces have no `id` in Hyprland's JSON, so they are matched by name and
switched to with `name:<name>`. Like special ones, they are listed only while
active or holding windows.

Special workspaces are tracked separately from normal active workspaces. Hyprland
keeps the normal workspace active underneath, so Qreep shows the normal active
workspace as filled and the active special workspace with an accent border.

Hovering a workspace uses the shared passive tooltip. Right-clicking a workspace
opens a clickable window list popup. Each row shows an icon and window title;
clicking focuses that client by address.

## Attention Dots

A workspace gets a dot with a "!", an outline and a tint when something on it wants
you. Hovering says what.

| Dot | Means | Goes away |
| --- | --- | --- |
| amber | a terminal rang its bell there | when you visit the workspace |
| amber | a program reported a `warning` | when the program says so, or dies |
| red | a program reported an `error` | when the program says so, or dies |

Any terminal program can ring, which is handy after something slow:

```bash
npm run build; printf '\a'
```

Programs report by writing a JSON file, see
[`tools/attention/README.md`](../../../../tools/attention/README.md). A bell on a
workspace you are already looking at is ignored. You were there.

The dots are not drawn while the bar is collapsed.

`qreep-bar-attention state` reports the red item as `problem`: where it is, since
when, and what broke; `null` when you are on that workspace. Mox reads that, and
comes over to wave and say it out loud. `errors` lists all of them, wherever you are.

## Later

The next sensible addition is a richer hover or right-click popup with grouped
and ungrouped window lists, if the current flat list starts feeling too flat.
