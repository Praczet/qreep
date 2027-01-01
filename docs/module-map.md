# Module map

What Qreep has, module by module. Moved out of `AGENTS.md` on 2026-12-21, where it
was loaded into every AI session, needed or not. Details live in module READMEs.


Qreep currently has:

- a `PanelWindow` bar with left, center, right, and overlay slots, on the top or bottom screen edge (`bar.position`, set in QyUI's Bar page; popups open towards the screen through `BarTheme.popupY()`);
- bar mode and bar screen runtime state in `modules/bar/BarModeService.qml`, exposed through IPC target `qreep-bar`; the bar starts on Hyprland's focused monitor, re-picks when its screen disappears, and moves on `qreep-bar moveToFocused` (Adam's Hyprland `monitors.lua` calls that after a lid/profile change) instead of following focus around; when Hyprland closes its surface because the output went away, `shell.qml` rebuilds the whole bar, which keeps what `settings.json` holds and resets the rest, including a temporary IPC mode;
- current bar modes:
  - `reserved`: normal bar, keeps layer-shell exclusive zone;
  - `overlay`: normal bar, no exclusive zone;
  - `collapsed`: compact top strip unless a visible pinned pill needs overlay space;
- pill state in `modules/bar/BarPillStateService.qml`, exposed through IPC target `qreep-bar-pill` and saved to `settings.json`;
- user settings in `~/.config/qreep/settings.json`, read through `core/QreepConfig.qml` (`theme.config`). It holds only what differs from defaults, is watched, keeps the last good values and refuses to write while the file is invalid JSON. Saved so far: `bar.mode` (start mode, set from QyUI or by hand; IPC mode changes stay temporary), `bar.position` (`top` or `bottom`), `bar.slots`, `bar.hiddenPills`, `bar.pinnedPills`, `bar.vitals.indicators`, and the `bar.workspaces.*`, `bar.calendar.*`, `bar.wayvibes.*` and `bar.clock.maxEventDots` rows from `modules/qyui/QyuiCatalog.qml`;
- pill slots and order in `modules/bar/BarLayoutService.qml`, exposed through IPC target `qreep-bar-layout`; `launcher` and `power` can move but not hide;
- current runtime pill IDs: `clock`, `workspaces`, `mpris`, `timer`, `record`, `awake`, `dnd`, `upchecker`, `monitorprofile`, `nightlight`, `borg`, `potato-fast`, `vitals`, `battery`, `network`, `language`, `wayvibes`, `volume`, and `tray`;
- enabled unpinned pills become 15px collapsed strips in collapsed mode; expanded pinned pills stay full-size, overlay content, use no top padding, and do not reserve Hyprland space;
- a reusable `QreepModule` wrapper with hover, left/middle/right click, overlay, and shared-tooltip request support;
- a launcher button in the left slot that delegates to `LauncherService`;
- a skyline button (`city`) between it and the workspaces that toggles the city page;
- a Hyprland workspaces module in the left slot with active/occupied workspace state, click/scroll switching, and a clickable client popup;
- attention dots on that module: amber when a terminal rings its bell on a workspace you are not looking at (Hyprland's `bell` event), red or amber from report files in `$XDG_RUNTIME_DIR/qreep/attention/` (contract and Vite plugin in `tools/attention/`);
- a Borg status pill in the right bar slot: hover is a one-line summary, left click opens one panel (`BorgPanel.qml`) with borg-pulse's status card when idle, the progress from `~/.cache/qreep/borg/state.json` while a backup runs (it opens by itself then, without taking focus), and Check again / Back up now buttons; right click does nothing on purpose; IPC `qreep-borg` adds `togglePanel` and `backup`;
- a Potato Fast pill first in the center slot, backed by `potato-fast --json`, with a real progress fill and IPC refresh/pulse through `qreep-potato-fast`;
- a Timer pill in the center slot after Potato Fast, shown only while a timer exists, with a countdown pie, plain count-up time, left-click panel open, middle-click pause/resume, and right-click stop;
- a clock with optional seconds, current-day event dots, JSON-backed event tooltip content, and optional next personal-event hints; event dots stay popup-based for placement and are suppressed while shell fullscreen surfaces are open;
- a full-screen calendar page (`qreep-calendar-page` IPC) with a month card, the chosen day as a line of hours and its events, optional next personal-event section, sync line, and click behavior where left opens the calendar, middle toggles seconds, and right confirms a manual pull;
- calendar sync helpers for local cache JSON, Google OAuth read-only events, Microsoft ICS, and Microsoft Graph; `qreep-calendar-pull` wraps configured providers and writes `~/.cache/qreep/calendar/state.json` plus `~/.cache/qreep/calendar/final.json`;
- a user systemd calendar timer installed by `scripts/install`, quiet by default, while manual clock pulls call `qreep-calendar-pull --notify`;
- a MonitorProfile pill that watches runtime JSON, sorts monitors by position, and shows internal/external display icons plus a plain tooltip;
- an MPRIS pill in the center slot with current playback state, track columns, animated notes, preview tooltip, and right-click player popup;
- one shared popup tooltip with delayed show/hide and scale animations;
- a Battery pill in the right slot backed by `Quickshell.Services.UPower`;
- a Vitals pill in the right slot (before Battery) holding runtime-toggleable CPU usage/temp/fan, per-thread usage, per-core temp, battery, and disk gauges/pies, exposed through IPC target `qreep-vitals`, hidden when no indicator is on, and opening Aegis on left click; sensors come from shared `core/SystemSensorsService.qml` (hosted by `shell.qml`), which only polls for groups a consumer demands;
- shared `core/WeatherService.qml` (hosted by `shell.qml`, IPC `qreep-weather` with `refresh` and `state`) asks Open-Meteo every 30 minutes and writes a coarse, location-free snapshot to `~/.cache/qreep/weather/current.json` for Mox (FoviaSprout's `qreep-weather` target) and for the plants wallpaper (`../../../python/plants`, which also reads the optional `windDirectionDeg`); location comes from `weather.latitude` / `weather.longitude` / `weather.timezone` in `settings.json` (default Luxembourg), `weather.enabled: false` turns it off; the dashboard weather block shows the same answer and fetches nothing;
- a Network pill, a popup for known networks and devices, and a Network window or full-screen page (`Ctrl+Enter`, saved as `network.mode`; IPC target `qreep-network`) for wired, Wi-Fi, and Bluetooth state/actions through Quickshell networking services plus a few boring `nmcli` details;
- a Volume pill backed by shared `core/SoundService.qml`, with click-to-mute, scroll-to-change volume, right-click opening the Sound device picker, and OSD feedback through `shell.qml`;
- a Power feature controller in `modules/bar/features/power/Power.qml` that owns `PowerService` and lazy-loads its panel (`qreep-blurred-power` sidebar, `qreep-power` full-screen page);
- the Power panel: a right-side card with a gliding highlight, or with `qreep-power toggleFullscreen` a full-screen page in the journal style (time, uptime, a card per action); destructive actions ask inside their row or card;
- confirmed power actions wired through `modules/bar/features/power/PowerService.qml`;
- an Upchecker feature controller in `modules/bar/features/upchecker/Upchecker.qml` that owns `UpcheckerService` and lazy-loads its panel, a card hanging from the bar (`qreep-blurred-upchecker`) with updates sorted by size and the chosen one opened in place;
- a top-level Aegis module in `modules/aegis/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-aegis`, using the shared dashboard renderer with `modules/dashboard/configs/aegis_dashboard.json` and the Aegis feature/service under `modules/dashboard/features/aegis/`;
- a top-level Dashboard module in `modules/dashboard/`, hosted directly by `shell.qml`, using `modules/dashboard/configs/main_dashboard.json` and not waking Aegis just because Aegis exists; the main dashboard is for life, not the system (system blocks go to Aegis): besides clock, weather (the sky card, also on the calendar page), POTATO charts and Hablo it has `today` (calendar + Schedule states), `potato-fast`, `books` (Logseq `type:: book` pages, stats by medium), `commits` (your git commits across `~/Development`, work vs personal) and `birthdays` (headings of `~/Notes/docs/me-social.md` only), each documented in `modules/dashboard/README.md`;
- a top-level Bloom module in `modules/bloom/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-bloom`, and watching Unclaimed Bloom runtime cache files;
- a top-level Clipboard module in `modules/clipboard/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-clipboard`, and backed by `clipvault`;
- the Clipboard panel currently supports a bottom overlay, search/filter, pins filter, keyboard navigation, text/code/color/image cards, runtime image previews, restore notifications, delete, and star/unstar metadata in `~/.local/share/clipvault/pinned.json`;
- a top-level Displays module in `modules/displays/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-displays`: a normal window or a full-screen page (`Ctrl+Enter` or `toggleMode`, saved as `displays.mode`), monitors drawn to scale, dragged into place, with mode, scale, rotation and on/off, saved as profiles in `~/.config/qreep/displays.json`; Hyprland's `monitors.lua` applies them, and a prompt reverts a change after 15 seconds unless it is kept;
- a top-level Hablo module in `modules/hablo/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-hablo`: the q-hablo French game in one normal Hyprland window with a menu on the left (`HabloRail.qml`) and one header for every task (`HabloHeader.qml`), or a full-screen page (`Ctrl+Enter`, `hablo.mode`), designed and documented in `docs/q-hablo.md`; answers are logged to `data/hablo.db` through the `sqlite3` CLI;
- a top-level QuestLog module in `modules/questlog/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-questlog` (`toggle`, `showMe`, `hideMe`): watches the QuestLog files of the Places projects, for the quest journal (one page, a card per project) and a bar pill (`questlog`) that shows the latest quest as a wave;
- a top-level Expose module in `modules/expose/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-expose` (`SUPER+Tab`): all workspaces as small copies of their screens, with previews in place, search that dims, go to a window or bring it here; its service also finds and focuses windows for KIP's `/win`;
- a top-level bymyheart module in `modules/bymyheart/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-bymyheart` (`toggle`, `showMe`, `hideMe`, `learn <name>`, `read <absolute path>`), a full-screen page for learning a text by heart: five stages from the full text to nothing, and a Pocket TTS lector with listen, echo and together; `read` (or the command `bymyheart file.md`) shows any Markdown file on the same drum, without stages, plant or sound until asked; `tools/bymyheart/bymyheart` owns the texts and audio in `~/Data/qreep/bymyheart/`, which never go into git;
- a top-level bymymind module in `modules/bymymind/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-bymymind` (`toggle`, `showMe`, `hideMe`, `read <absolute path>`), a full-screen page that shows any Markdown file (or, with the command `bymymind`, a Logseq page by name) as a mind map; read-only, steered by `<!-- map: ... -->` comments in the file; `tools/bymymind/bymymind` turns the file into the tree;
- a top-level bymysoul module in `modules/bymysoul/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-bymysoul` (`toggle`, `showMe`, `hideMe`, `read <absolute path>`), a full-screen page that draws the `bymysoul` code blocks of a Markdown file (or, with the command `bymysoul`, a Logseq page by name) as diagrams; read-only. `tools/bymysoul/` reads the text and chooses rows and columns, `components/QyDiagram*.qml` measure and draw, and know nothing of the page;
- a top-level Qookbook module in `modules/qookbook/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-qookbook` (`toggle`, `search <words>`, `add <link, absolute path of a PDF, or text>`; `/recipes` and `/recipe` in KIP, the command `qookbook`): a full-screen page with the recipe pages on shelves and the chosen one beside them (`QookbookBody.qml`, no Quickshell), Enter shows it large with `QyDiagramStage`; the week below the shelves is the Logseq page `Meals`, planned with the keys or by dragging, and Ctrl+L turns it into a shopping list, kept on the Logseq page `Shopping` (`QookbookShopping.js`, `tools/qookbook/shopping.py`), to print with `lp` or to read with the phone (`qrencode`); Ctrl+T asks for a recipe that is written down nowhere (`QookbookInterview.qml`, `tools/qookbook/recipe_talk.py`) (`tools/qookbook/meals.py`, settings `qookbook.weekStart` and `qookbook.myWeek`); `tools/qookbook/qookbook shelf` reads the pages; `qookbook add` copies the facts a recipe page states as JSON-LD or microdata, asks `qookbook.ai` for the rest, compares the two, and leaves a draft of a new Logseq page in Platen; a notification opens it;
- a top-level Fast Password module in `modules/fastpassword/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-fast-password`, authenticating before the chooser opens (a full-screen page in Triage's style, with counts per vault and no window mode on purpose), listing allowlisted KeePass entry names through `qreep-pass-list`, copying through `qreep-pass-copy` with a short-lived auth stamp, and showing entries marked `"kind": "note"` in the panel through `qreep-pass-show` (notes attribute only, plain text, cleared on close or after 90 idle seconds);
- a top-level KIP module in `modules/kip/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-kip` (bound to `SUPER+SPACE` and `SUPER+slash`; `SUPER+F2` opens it on `/run` and `SUPER+F1` on `/keys` via `toggleWith`), with open and close effects chosen in QyUI (`kip.openEffect`, `kip.closeEffect`; films in `KipFilm.js` driven by one `openProgress` value, input typeable at once), the wallpaper ending in moving water (`KipWater.qml`), data-driven slash commands, event-keyed microcopy, and a `KipJarvisService` adapter that runs `jarvis --json` (notes search, note-grounded ask, general chat) with per-request processes and cancellation; `KipMockService` remains for UI work without Ollama. Commands: `/ask` (general local-model chat), `/notes-ask` (note-grounded answer), `/ask-chat` (opens the question on chatgpt.com), `/ask-claude` (through `claude -p`), `/browse` (folder walker, input is the path), `/rg` (ripgrep contents search), `/mox` (Mox's IPC in Fovara, curated by `KipMoxCatalog.qml`: how he feels with reasons, sleep, dance, dream, skins; each call also sends `fromKeeper` so it counts as Adam's attention), `/qreep` (Qreep IPC actions listed live from `quickshell ipc --pid <self> show`, curated into grouped, iconed actions by `KipQreepCatalog.qml`; catalog `toggles` actions such as vitals indicators and pill show/pin open a switch list fed by their state function; `Ctrl+H` shows the raw rest), `/notes`, `/last`, `/fd`, `/tldr` (read from the local tldr cache, never the network), `/keys` (Hyprland binds from `hyprctl binds -j`, Enter copies the keys), `/p` (projects from the Places service; Enter opens Places on one, Ctrl+Enter its editor), `/ssh` (the Places ssh blocks' hosts via `PlacesService.sshHosts`, reachability chip, Enter runs `kitten ssh` in kitty), `/help` (generated from the command registry). KIP opens as an app launcher (`KipAppService`/`KipAppView`, also `/app`): empty input and plain text show desktop entries with Your usual (sized by use, recent ones glowing) from a launch log at `~/Data/sqlite/qreep/kip/apps.db` (sqlite3 CLI), grouped by category / name / A–Z (`Ctrl+G`) as grid or list (`Ctrl+L`). Answers render through `KipMarkdown.qml` into one selectable rich-text view with Copy on code blocks and Enter actions;
- Jarvis itself lives in `tools/jarvis/` (imported 2026-10-15) and installs to `~/.local/bin/jarvis`; its answer policy comes from `tools/jarvis/prompts/*.md`, installed to `~/.config/jarvis/prompts`. Edit the repo copy, never the installed one. The `--json` output is KIP's contract;
- the `kip` terminal command lives in `tools/kip/` and installs to `~/.local/bin/kip`; `kip`, `kip try`, `kip idea` and `kip todo` write lines to today's Logseq journal through `lsq` and never touches the Jarvis index;
- a top-level Notification module in `modules/notification/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-notification`, and backed by `Quickshell.Services.Notifications.NotificationServer`; do-not-disturb (`toggleDnd`, `setDnd on|off`) keeps popups quiet while you or a running recording hold it, still collecting everything in the center and letting critical ones through, with a center-slot `dnd` pill that exists only while it is on;
- notification popups and the notification center use masked layer surfaces so transparent areas pass pointer input through; do not remove those masks just because the surface looks transparent;
- notification popup action handling is intentionally id-based because invoking an action can close/destroy the notification object before animations finish. Do not change action clicks back to delayed object-based dismiss unless crash reports are the desired feature;
- a top-level Orbit module in `modules/orbit/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-orbit` (`showWith <name>`, `toggleWith <name>`; `SUPER+CTRL+SPACE` runs `toggleWith app`), drawing one JSON tree from `~/.config/qreep/orbit/` as a centre node and one slowly turning ring, up to four fading parents behind it, with letter, `Tab`, and `Enter` navigation, `app` / `exec` / `ipc` actions with an optional `delay`, `itemsSource` to pull in another file, `doc` to open a file with any app that can, `itemsFrom` (`{exec}` or `{ipc}`, run on each open, 2 s timeout) for children a program prints as JSON, `active` for a halo on the current choice, and an `F1` debug panel. It only reads its files;
- a top-level Quickshell OSD module in `modules/osd/` with IPC methods for plain messages, JSON-backed messages, progress displays, volume, microphone, brightness, and player controls;
- a top-level Places module in `modules/places/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-places` (bound to `SUPER+grave`), replacing the old `places-rofi` project picker: a window, or a full-screen page after `Ctrl+Enter` (remembered as `places.mode`), with a filterable, grouped project list and a page per project: a few big numbers (to push, waiting, last commit), a year of commits as a wave, the current quest (from the QuestLog module, Enter opens the journal) and one file list with tabs (changed, pinned, recent, docs, commits); place pages show numbers from their blocks and the four latest projects as waves; projects and non-project places (pages of `apps` / `documents` / `folders` / `folder` (live listing of one path) / `ssh` (~/.ssh/config hosts, Enter = kitty ssh) / `usb` (lsblk while open, udisksctl mount/unmount/eject) / `smb` (gio mount; password only in GNOME Keyring under service=qreep-places-smb, passed on stdin, dialog when missing) / `calendar` (bar clock event files) / `todos` (Logseq TODO lines via `rg`, opened through `Kip.runAction`) blocks; projects take blocks too, every entry and block honours `"enabled": false`) come from `~/.config/qreep/places.json` (watched), and actions open the project in the configured editor, superfile, or a terminal. Places only reads; it writes nothing but the processes it launches;
- a top-level Polkit module in `modules/polkit/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-polkit`, using `Quickshell.Services.Polkit.PolkitAgent` when it can register as the session agent, and keeping demo IPC for visual work while `hyprpolkitagent` still owns authentication;
- a top-level Prism module in `modules/prism/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-prism` (`SUPER+P` runs `pick`, hyprpicker with copy; `SUPER+SHIFT+P` toggles the window, a normal Hyprland `FloatingWindow` like Wallpaper): colour History fed by picks and by a `wl-paste --watch` that keeps any copied `#hex` / `rgb()` / `hsl()`, Favourites, and named Palettes of combos (each combo one or more colours, shown as a poster: one band per colour, lettered in the combo colour with the best contrast), stored in `~/Data/qreep/prism/prism.json`; new colours get the nearest CSS name. Step 2 (the universe: hue ring, sliders, harmonies, save a harmony as a combo) is built;
- a top-level QyUI module in `modules/qyui/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-qyui`: the settings window, a normal Hyprland `FloatingWindow` or a full-screen page (`Ctrl+Enter` or `toggleMode`, saved as `qyui.mode`), with a Bar page (start mode, slot columns with drag and keyboard moves, a dot per pill, one detail card with the show/pin switches and Vitals indicators) and data-driven settings pages listed in `QyuiCatalog.qml` (Workspaces, Calendar, Wayvibes; row types `bool`, `int`, `slider`, `choice`). It owns no settings; it goes through the bar's services and `settings.json`, and defaults stay in the theme files, read through `qreep.config.bool` / `int` / `choice`. Shared controls live in `components/` as `QySwitch`, `QyButton`, `QySegmented`, `QyStepper`, `QySlider`; they take a `tokens` object, which is `QyuiTheme` for the panels that borrow them and `QyuiLook` for the window itself;
- a top-level Screenshot module in `modules/screenshot/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-screenshot` (bound to `Ctrl+Print`): a small keyboard-first panel that picks a delay and backend, closes, runs `slurp`, waits, then captures the remembered region;
- a top-level Record module in `modules/record/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-record`: a keyboard-first picker (region via `slurp`, whole output via `slurp -o`, remembered audio choice: off, what you hear, microphone) that runs `wf-recorder` into `~/Videos/qreep/`, a center-slot pill that exists only while recording (breathing red dot, elapsed time, left click stop-and-save, right click discard) restored from `~/.cache/qreep/record/state.json` after a shell restart, and a save notification with the file path;
- a top-level Awake module in `modules/awake/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-awake` (`start`, `startFor <30m|1h|1h30m>`, `stop`, `toggle`, `state`): Quickshell's `IdleInhibitor` hung off the bar window, held by you or by a running recording, never saved, with a center-slot `awake` pill (cup and time left) that exists only while held;
- a top-level Sound module in `modules/sound/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-sound`: a keyboard-first default output/input picker (opened by the volume pill's right click; `M` opens `pavucontrol`) and `orbitOutputs` / `orbitInputs` JSON for Orbit `itemsFrom`; device lists and switching live in `core/SoundService.qml`;
- a top-level Night Light module in `modules/nightlight/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-nightlight` (`preset soft|warm|night|off`, `set <K>`, `warmer`, `cooler`, `toggle`, `state`, `orbitPresets`): a remote for `hyprsunset`, which keeps the state; a right-slot `nightlight` pill (moon tinted by temperature, left click opens an On/Off + presets popup, scroll ±250 K) shown while hyprsunset answers, dim when off;
- a top-level Focus module in `modules/focus/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-focus` (`start <duration> <label>`, `stop`, `state`): a timer countdown that holds popups back while it runs, and says afterwards how many waited and from which apps; also `/timer focus 50m EOS` in KIP;
- a top-level Resume module in `modules/resume/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-resume` (`toggle`, `showMe`, `hideMe`, `greet`, `unlocked <seconds>`, `state`): "Where was I?", the three projects touched last (at work, by the monitor profile, only the Places `Work` group) and what they wait for, and the newest open Logseq todos through `kip` (the ones with a day hang on a line, late to coming week, and send one notification on the day, `tools/resume/reminders.py`), with a bar pill (`resume`) whose badge counts what is late or for today, on request, after unlocking a screen locked for 5 minutes or more, and after 45 minutes away; read by `tools/resume/resume.py`, stores nothing but the ids and dates of todos already told (`~/.local/state/qreep/todo-reminders.json`);
- a top-level Backup module in `modules/backup/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-backup` (`toggle`, `showMe`, `hideMe`, `refresh`, `state`), also opened by **Details** in the bar's Borg panel: one full-screen page with the last backup's age, four weeks of runs as a wave, the Home NAS and Atlas targets, the rules read from the Borg scripts, and how to restore (Mount the latest runs `borg-mount-last` / `borg-umount-last`); the facts come from `tools/backup/backup.py`, which never opens the repository;
- a top-level Doctor module in `modules/doctor/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-doctor` (`toggle`, `showMe`, `hideMe`, `check`, `later <id> <1d|1w>`, `state`): a bar pill (`doctor`) and one notification while something is wrong (disk, failed services, Borg, database dumps, old snapshots), nothing otherwise; the checks are in `tools/doctor/doctor.py`;
- `qreep` (`scripts/qreep_v0.0.1`): `qreep list` shows every IPC command of the running shell, `qreep doctor` calls one; names and arguments come from `quickshell ipc show`, labels from `KipQreepCatalog.qml`, tests in `tools/qreep/`;
- `qreep-attention` (`scripts/qreep-attention_v0.0.1`): `qreep-attention run -- npm test` puts a red dot on the terminal's workspace when the command fails, until it passes; see `tools/attention/README.md`;
- a top-level Schedule module in `modules/schedule/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-schedule` (`list`, `state <id>`, `run <id>`, `allow <id>`): daily tasks from `~/.config/qreep/schedule.json` (watched), each walking should -> can -> doing -> done with its state in `~/.cache/qreep/schedule/<id>.json`; `onShould` opens a gate that anyone (Mox, a script, `allow`) closes by writing `"canI": "yes"`, with a `canTimeoutSeconds` fallback; tasks sharing a `group` replace each other on catch-up, and a new task waits for its first real time. Qreep knows nothing about Mox; he takes part only through the gate. `qreep-bar-attention state` now also reports every pill's position under `pills`, and the bar's screen edge under `edge`, so visitors can find any pill and Mox can follow the bar to the bottom;
- a Wayvibes pill in `modules/bar/features/wayvibes/` (runtime pill `wayvibes`, IPC `qreep-wayvibes`): click toggles key/click sounds through `~/.local/bin/wayvibes-manager`, hover shows profile and keyboard/mouse state, right click opens a popup with per-device volume sliders that set each `wayvibes` PipeWire stream live (matched by pid, saved per role as `bar.wayvibes.keyboardVolume` / `mouseVolume`); the icon is a white symbolic SVG in `assets/bar/` tinted with `MultiEffect`;
- a system tray pill in `modules/bar/features/tray/` (runtime pill `tray`) hosting StatusNotifier items, hidden while none are registered;
- a top-level Timer module in `modules/timer/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-timer`, with count-up/countdown modes, duration and finish-at starts, presets, labels, pause/resume, stop, selectable completion feedback through notify-send or Qreep OSD, OSD completion using bottom-center placement for 10 seconds with a 128px alarm icon, persisted state at `~/.cache/qreep/timer/state.json`, and a bar pill fed by the same service;
- a top-level City module in `modules/city/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-city` (`toggle`, `showMe`, `hideMe`, `refresh`, `toggleMode`, `toggleLook`): why the city on the wallpaper looks as it does, its air, its day and its sky, on a full-screen page (layer `qreep-city`) or, after `Ctrl+Enter` (remembered as `city.mode`), a normal window titled "Qreep City"; the same page has the clerk's terminal (`Ctrl+K`), the drawers (`Ctrl+D`) and the numbers to sort (`Ctrl+N`), which run only `wildpaper`, never a shell, both showing `CityBody`; `CityService` is the only one that runs `wildpaper status --json`, on opening, on `Ctrl+R` and once a minute while open, never while closed; the wording is in `CityText.qml`, tested by `tests/tst_city_text.qml`;
- a top-level Triage module in `modules/triage/`; its Rust helper lives in `tools/triagectl/`, installs as `triagectl`, stores local state in SQLite, is read-only against system package state in v1, and shares package-update context with Upchecker; the surface is a full-screen page on layer `qreep-triage` or, after `Ctrl+Enter` (remembered as `triage.mode`), a normal window titled "Qreep Triage", both showing `TriageBody` (five clickable counts, the package list, the chosen package with its direct neighbours drawn as curves, its decision); the page blurs the wallpaper itself;
- a top-level Wallpaper module in `modules/wallpaper/`, hosted directly by `shell.qml`, exposed through IPC target `qreep-wallpaper` (bound to `SUPER+T`; Unclaimed Bloom's `wallset` without a path opens it), replacing wallset's rofi picker: a normal Hyprland `FloatingWindow` (like Prism) with a grid (S/M/L/XL tiles) or list of `~/.config/backgrounds`, a preview pane for list/S/M, filter by name, hex, or CSS colour name (palettes extracted by `wallpaper-thumbs`), view and size remembered in `~/.local/state/qreep/wallpaper.json`; Enter runs `wallset <path>` (sow, grow, awww, plant). Thumbnails (800x600 and 400x300, letterboxed) are made by the `wallpaper-thumbs` worker into `~/.cache/qreep/wallpapers/`, in parallel, only for new or changed images;
- feature-local theme sections exposed through `theme/QreepTheme.qml`;
- an Unclaimed Bloom palette contract consisting of `theme/colors/template.qml` and `theme/colors/UnclaimedBloomColors.qml`;
- watched local/generated calendar sources loaded through `modules/bar/features/clock/EventStore.qml`: repo `events.json`, `~/.cache/qreep/calendar/events.json`, and `~/.cache/qreep/calendar/microsoft-events.json`;
- personal calendar events are currently title-prefixed with `AD...`; when `CalendarTheme.showUpcomingPersonalEvents` is true, the clock tooltip and today's agenda append up to `CalendarTheme.upcomingPersonalEventLimit` upcoming personal events after the normal remaining-today events.

Useful bar IPC commands:

```bash
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-bar getMode
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-bar setReserved
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-bar setOverlay
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-bar setCollapsed
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-bar toggleOverlay
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-bar toggleCollapsed
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-bar moveToFocused
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-bar getScreen
```

Useful pill IPC commands:

```bash
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-bar-pill state clock
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-bar-pill disablePill clock
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-bar-pill enablePill clock
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-bar-pill togglePill clock
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-bar-pill expandPill clock
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-bar-pill collapsePill clock
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-bar-pill togglePinned clock
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-bar-pill listPills
```

Useful clipboard IPC commands:

```bash
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-clipboard toggle
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-clipboard showMe
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-clipboard hideMe
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-clipboard refresh
```

Useful dashboard IPC commands:

```bash
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-dashboard toggle
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-dashboard showMe
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-dashboard hideMe
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-dashboard refresh
```

Useful Aegis IPC commands:

```bash
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-aegis toggle
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-aegis showMe
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-aegis hideMe
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-aegis refresh
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-aegis setMode full
```

Useful Bloom IPC commands:

```bash
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-bloom showBloom default ""
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-bloom doneBloom
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-bloom pickupBloom
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-bloom hideBloom
```

Useful Expose IPC commands:

```bash
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-expose toggle
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-expose showMe
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-expose hideMe
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-expose refresh
```

Useful timer IPC commands:

```bash
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-timer toggle
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-timer showMe
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-timer hideMe
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-timer startTimer "Focus"
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-timer startCountdown 25m "Pomodoro"
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-timer startCountdownUntil 15:03 "Tea"
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-timer setNotificationMode osd
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-timer pause
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-timer resume
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-timer toggleRunning
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-timer stop
```

Useful awake and do-not-disturb IPC commands:

```bash
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-awake toggle
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-awake startFor 1h
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-awake state
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-notification toggleDnd
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-notification dndState
```

Useful schedule IPC commands:

```bash
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-schedule list
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-schedule run night
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-schedule allow night
```

Useful night light IPC commands:

```bash
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-nightlight preset warm
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-nightlight set 4500
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-nightlight state
```

Useful sound IPC commands:

```bash
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-sound toggle
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-sound state
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-sound setOutput <pipewire-id>
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-sound orbitOutputs
```

Useful record IPC commands:

```bash
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-record toggle
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-record showMe
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-record hideMe
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-record start region
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-record start output
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-record stop
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-record discard
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-record setAudio desktop
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-record state
```

Useful QyUI IPC commands:

```bash
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-qyui toggle
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-qyui showMe
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-qyui hideMe
```

Useful notification IPC commands:

```bash
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-notification toggleCenter
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-notification showCenter
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-notification hideCenter
quickshell --path ~/Development/Hyprland/quickshell/Qreep ipc call qreep-notification dismissAll
```

Notification testing helper:

```bash
scripts/qreep-notification-test-batch_v0.0.1 --delay 0.4
```
