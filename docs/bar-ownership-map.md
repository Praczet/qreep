# Bar Ownership Map

This is the current ownership map for `modules/bar/Bar.qml`. It is a snapshot,
not a constitution. Update it when ownership moves, or future Adam gets to
practice archaeology again.

## Bar Surface

`Bar.qml` is the visible top bar and owns the layer-shell surface:

```qml
WlrLayershell.namespace: "qreep-bar"
```

It also owns the slot layout:

- left slot;
- center slot;
- right slot;
- overlay layer;
- collapsed/reserved/overlay height and exclusive-zone behavior;
- mask regions for the active pill slots.

That part belongs in the bar. The bar is allowed to be the bar. Brave stance.

`shell.qml` owns one thing about it: the rebuild. Hyprland closes a layer surface
when its output goes away, and re-showing that window on Quickshell 0.3.2 comes
back as a normal tiled window. So `Bar` closing makes `shell.qml` deactivate its
`LazyLoader` and activate it again after `surfaceRebuildDelay`. Everything created
inside `Bar.qml` restarts. Pill state and the saved mode come back from
`settings.json`; a temporary IPC mode does not.

## Bar State

The bar directly creates these bar-level state objects:

| Object | Kind | Notes |
| --- | --- | --- |
| `BarModeService` | bar mode service | Owns reserved, overlay, and collapsed runtime mode state. |
| `BarPillStateService` | pill state service | Owns runtime pill add/remove state and collapsed-mode pinning for registered bar pills. |
| `Core.Log` | shared support service | Used by bar-owned services for logging and notifications. |
| `ClockFeature.EventStore` | shared feature data | Loaded for the clock, calendar popup, event indicators, and reminders. |
| `ClockFeature.CalendarReminder` | reminder controller | Watches `EventStore` and emits calendar reminders. |

`shell.qml` passes the top-level timer, record, awake, notification and sound
controllers/services into `Bar.qml`. The bar uses those public APIs for the
timer, record, awake, dnd, doctor, resume and questlog pills and the volume pill's right click; it does
not own their panels or state.

## Feature Services

The bar directly creates these feature services and passes them into buttons,
popups, or panels:

| Service | Consumers | Current shape |
| --- | --- | --- |
| `Power` | `PowerButton`, `PowerPanel` | Feature controller owns the service and lazy standalone layer panel. |
| `MonitorProfileService` | `MonitorProfileButton` | Small button/service pair. Leave alone until it grows teeth. |
| `MprisService` | `MprisButton`, `MprisTooltip`, `MprisPanel` | Larger anchored feature with button, tooltip, and panel. Watch it. |
| `LauncherService` | `LauncherButton` | Small command runner; the command is now `qreep-kip toggle`. Fine where it is. |
| `BatteryService` | `BatteryButton` | Small status pill. Fine where it is. |
| `Network` | `NetworkButton`, `NetworkPanel`, `NetworkWindow`, `NetworkPage` | Controller: owns `NetworkService`, IPC, and the lazy window or page. The popup is hosted by the bar. |
| `Vitals` | `VitalsButton` | Indicator controller over shell-hosted `core/SystemSensorsService`; only active while the pill is visible. |
| `LanguageService` | `LanguageButton` | Small Hyprland keyboard-layout pill. Fine where it is. |
| `Core.SoundService` | `VolumeButton`, OSD signal bridge | Shared audio service plus bar button and OSD signal. Keep the shell bridge explicit. |
| `WorkspaceService` | `Workspaces`, `WorkspaceClients` | Bar-owned workspace pill plus anchored client popup. |
| `BorgService` | `Borg`, `BorgPanel` | Bar-owned status pill plus one panel: status card, progress during a backup, Check again and Back up now. |
| `PotatoFastService` | `PotatoFastButton` | Bar-owned center pill that displays POTATO state and refreshes with a pulse. |
| `Upchecker` | `UpcheckerButton`, `UpcheckerPanel` | Feature controller owns the service and lazy standalone layer panel. First split done; suspiciously civilized. |

## Small Bar Controls

These visual controls are created directly in bar slots and are currently fine
as bar-owned objects:

| Slot | Object | Behavior |
| --- | --- | --- |
| Left | `LauncherButton` | Click opens KIP through `qreep-kip toggle`. |
| Left | `CityButton` | Click toggles the city page (`cityController`, the City module in `shell.qml`). |
| Left | `Workspaces` | Runtime pill visibility/pinning; shows workspace client popup. |
| Center | `PotatoFastButton` | Click refreshes POTATO health state. |
| Center | `TimerButton` | Click opens the shell-level timer panel; middle toggles running; right stops. |
| Center | `RecordButton` | Shell-level record pill; exists only while wf-recorder runs. Left stops and saves; right discards. |
| Center | `AwakeButton` | Awake module pill; exists only while idle is held off. Left drops your hold. |
| Center | `DndButton` | Notification do-not-disturb pill; exists only while quiet. Left turns your hold off. |
| Center | `Clock` | Runtime pill visibility/pinning; left opens calendar; right confirms manual pull. |
| Center | `MprisButton` | Click toggles playback; right-click opens player panel. |
| Right | `UpcheckerButton` | Click asks the `Upchecker` controller to toggle the update panel. |
| Right | `MonitorProfileButton` | Shows monitor profile state. Left click toggles the top-level Displays window; right click opens `MonitorProfilePopup`. |
| Right | `NightLightButton` | Night Light module pill; shown while hyprsunset answers, dim when off. Left opens the On/Off + presets popup (`NightLightPopup`), scroll warms/cools. |
| Right | `Borg` | Left click opens `BorgPanel` (status, progress, Check again, Back up now). No right click. |
| Right | `VitalsButton` | Runtime-toggleable gauges; hidden when no indicator is on. Click toggles Aegis through `aegisController`. |
| Right | `BatteryButton` | Shows battery state. |
| Right | `NetworkButton` | Click toggles network panel. |
| Right | `LanguageButton` | Shows the active keyboard layout; click switches to the next configured layout. |
| Right | `VolumeButton` | Click toggles mute, right-click opens the Sound device picker, scroll adjusts volume. |
| Right | `Tray` | StatusNotifier items in one pill; hidden while no item is registered. |
| Right | `PowerButton` | Click toggles power panel. Hidden in collapsed mode. |

Small controls can stay in `Bar.qml` until they need their own controller. The
crime is not a button in a bar. The crime is making the bar remember every
full-screen panel's childhood.

## Pill Layout

`BarLayoutService` owns which slot each item sits in and the order, saved as
`bar.slots` in `settings.json`. IPC target `qreep-bar-layout` has `listSlots`,
`movePill <id> <slot> <position>`, and `resetLayout`. `Bar.qml` declares each item
once in its default slot and moves it with `applyPillLayout()`. The ids stay the
same, so popups keep their anchors.

Leaving an item out of `bar.slots` does not hide it; it returns to the end of its
default slot. Hiding is pill state. `launcher` and `power` can move but cannot be
hidden, because they are the escape hatches.

QyUI's Bar page drives the same services through `Bar.qml`'s public aliases
(`layoutService`, `pillStateService`, `modeService`, `vitalsController`) and reads
`pillItems` to tell an enabled pill from one that is actually showing.

Panels do not follow every pill. The Upchecker and Power panels are standalone
layer surfaces and stay where they are.

## Runtime Pill State

Pill state has two independent flags, saved in `~/.config/qreep/settings.json` as
`bar.hiddenPills` and `bar.pinnedPills`:

| Flag | IPC | Meaning |
| --- | --- | --- |
| enabled | `enablePill` / `disablePill` / `togglePill` | Adds or removes the pill from the bar. |
| pinned | `expandPill` / `collapsePill` / `togglePinned` | In collapsed mode, shows the pill full-size instead of as a collapsed strip. |

Current behavior:

| Bar mode | Enabled | Pinned | Result |
| --- | --- | --- | --- |
| reserved / overlay | false | any | Pill is absent. |
| reserved / overlay | true | any | Pill is full-size. |
| collapsed | false | any | Pill is absent. |
| collapsed | true | false | Pill is a collapsed strip. |
| collapsed | true | true | Pill is full-size. |

Do not make `enablePill` auto-expand. That sounds helpful for about four minutes,
then the state model starts wearing a false mustache.

`Bar.qml` currently registers these runtime pill IDs with
`BarPillStateService`:

```qml
["clock", "workspaces", "mpris", "timer", "record", "awake", "dnd", "doctor", "resume", "questlog", "upchecker", "monitorprofile", "nightlight", "borg", "potato-fast", "vitals", "battery", "network", "language", "volume", "tray"]
```

Unknown pill IDs return an error. `listPills` returns the current state for all
known pills.

## Anchored Popups And Tooltips

The bar directly hosts these anchored or lightweight surfaces:

| Surface | Anchor / owner | Notes |
| --- | --- | --- |
| `SharedTooltip` | shared | Generic delayed tooltip surface. |
| `BorgPanel` | `Borg` | Left-click panel: status card when idle, progress while backing up, both actions; hidden when the Borg pill disappears. |
| `MprisTooltip` | `MprisButton` | Feature-specific preview tooltip. |
| `WorkspaceClients` | `Workspaces` | Anchored client list popup. |
| `Calendar` | `Clock` | Controller for the full-screen calendar page (`CalendarPage`, lazy, layer `qreep-calendar`), IPC `qreep-calendar-page`. |
| `CalendarPullConfirmPopup` | `Clock` | Anchored confirmation before manual calendar pull. |
| `ClockEventIndicators` | `Clock` | Popup-based event dots, suppressed while Dashboard, Expose, KIP, Orbit, or fullscreen Power is open (`shellFullscreenSurfaceOpen` comes from `shell.qml`). |
| `MprisPanel` | `MprisButton` | Anchored player panel. Larger than a tooltip, but still button-owned for now. |
| `NetworkPanel` | `NetworkButton` | Anchored network panel. |
| `NetworkWindow` / `NetworkPage` | `Network` | Every network and device; opened from the popup or `qreep-network`. |

These can remain visible-toggled for now. Destroying and recreating them would
mostly add ceremony and bugs, a classic two-for-one.

## Standalone Layer Panels

The bar routes to these standalone layer panels:

| Surface | Namespace | Current shape |
| --- | --- | --- |
| `PowerPanel` | `qreep-blurred-power` / `qreep-power` | Sidebar card or full-screen page, owned by `Power.qml` behind a `LazyLoader` that outlives the exit. |
| `UpcheckerPanel` | `qreep-blurred-upchecker` | Card hanging from the bar, owned by `Upchecker.qml` behind a `LazyLoader` that outlives the exit. |

These are the main reason this document exists. `Bar.qml` should route to these
features, not personally hold the furniture. Upchecker and Power have started
behaving. Suspicious, but useful.

## Shell-Level Modules

These are hosted by `shell.qml`, not `Bar.qml`:

| Module | Reason |
| --- | --- |
| `modules/notification/Notification.qml` | Shell-level notification popups and center. |
| `modules/timer/Timer.qml` | Shell-level timer panel and service; bar only displays the active timer pill. |
| `modules/record/Record.qml` | Shell-level recording with IPC `qreep-record`; bar only displays the recording pill. |
| `modules/awake/Awake.qml` | Shell-level idle inhibitor with IPC `qreep-awake`; bar only displays the awake pill. |
| `modules/schedule/Schedule.qml` | Shell-level timed tasks with IPC `qreep-schedule`; no bar pill. |
| `modules/nightlight/NightLight.qml` | Shell-level hyprsunset remote with IPC `qreep-nightlight`; bar only displays the night light pill. |
| `modules/sound/Sound.qml` | Shell-level device picker with IPC `qreep-sound`; the volume pill's right click opens it. |
| `modules/aegis/Aegis.qml` | Top-level system overview surface. |
| `modules/dashboard/Dashboard.qml` | Top-level dashboard surface with its own IPC and panel. |
| `modules/clipboard/Clipboard.qml` | Top-level clipboard work surface with IPC and a lazy panel. |
| `modules/expose/Expose.qml` | Top-level window overview with IPC and a fullscreen panel. |
| `modules/bloom/Bloom.qml` | Shell-level Bloom panel/status surface. |
| `modules/osd/Osd.qml` | Shell-level OSD surface and IPC service. |
| `modules/kip/Kip.qml` | Launcher and slash-command surface; the launcher button only calls its IPC. |
| `modules/places/Places.qml` | Project pages, in a window or full screen. |
| `modules/orbit/Orbit.qml` | Radial launcher overlay drawn from JSON; the bar only suppresses calendar dots while it is open. |
| `modules/wallpaper/Wallpaper.qml` | Wallpaper picker overlay. |
| `modules/prism/Prism.qml` | Colour history and palette overlay plus a clipboard watcher. |
| `modules/fastpassword/FastPassword.qml` | Polkit-gated password chooser. |
| `modules/polkit/Polkit.qml` | Session Polkit agent and prompt. |
| `modules/screenshot/Screenshot.qml` | Delayed region screenshot panel. |
| `modules/triage/Triage.qml` | Package triage surface; the bar's Upchecker gets `triageController` to open it. |

The bar also receives `timerController`/`timerService`, `aegisController`, and
`sensorsService` from `shell.qml`. Controllers go in; the bar does not create
them.

This is the right direction for surfaces that are not naturally bar-owned.

## Next Splits

Recommended order:

1. Revisit `Mpris` only if the panel/tooltip/service wiring keeps expanding.
2. Leave small anchored popups alone until there is real pain.

Keep each split as one reviewable unit. No renaming festival. No opportunistic
cleanup buffet. We have seen where that road goes.
