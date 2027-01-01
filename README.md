# Qreep

> A Quickshell-based desktop creature that is odd, small, memorable, slightly cursed, but friendly enough to become mine.

Qreep is my personal desktop shell for Hyprland.

It started as a Waybar-shaped learning project: one bar, a few pills, and the innocent belief that it would remain small. It has since grown into the place where I build the desktop surfaces I actually want to use — without trying to become a desktop environment, a universal framework, or a cathedral made entirely of QML.

![Qreep desktop](docs/assets/screenshots/qreep-bloom.png)

*A quiet desktop until I ask it to do something.*

## Why this creature exists

I like using things, but I also like understanding how they work.

Qreep is not an argument against Waybar, AGS, or somebody else's idea of a good desktop. Those projects helped me get here.

This one exists because learning is fun, experimentation is useful, and sometimes the best way to understand a shell is to build your own slightly questionable version of it.

It is the continuation of many ideas from my older AGS setup, now rebuilt around Quickshell and allowed to grow in a direction that feels more mine.

## What lives here

### The bar

The daily visible part of Qreep includes:

- Hyprland workspaces;
- clock and calendar;
- timer and countdown pill;
- POTATO fasting progress;
- MPRIS media controls;
- network, keyboard layout, volume, battery, and power controls;
- Vitals: small CPU, temperature, fan, battery, and disk gauges you switch on as needed;
- a system tray for the apps that insist on one;
- a launcher button (it opens KIP) and monitor-profile controls;
- update checking;
- Borg backup state and progress;
- the current quest, drawn as a small path;
- night light, light/dark mode, and keyboard click sounds;
- pills that show up only when they have a reason: recording, stay awake, do not
  disturb, and Doctor when something is wrong.

The bar sits on the top or bottom edge and can run in `reserved`, `overlay`, or `collapsed` mode. Individual pills may also be enabled or expanded independently, because apparently even a bar can have moods.

#### Workspaces

The workspace pill shows the active workspace, occupied workspaces, and the windows living inside them.

Hover one for a small map of what is on it.

![Qreep workspace tooltip](docs/assets/screenshots/qreep-workspace.png)

#### MPRIS

The media pill stays compact until it has something useful to say.

![Qreep MPRIS tooltip](docs/assets/screenshots/qreep-mpris-tooltip.png)

#### POTATO fasting

The POTATO fasting pill shows the current fast as a real progress bar, not a tiny terminal cosplay.

![Qreep POTATO fasting tooltip](docs/assets/screenshots/qreep-potato-tt.png)

#### Borg backup status

Qreep keeps an eye on Borg backups and can show both the last known state and live progress.

![Qreep Borg backup status](docs/assets/screenshots/qreep-borg.png)

#### Monitor profiles

The monitor-profile pill shows the active Hyprland monitor profile. A click opens Displays, where the screens can be dragged around; a right click lists the profiles.

![Qreep monitor profile](docs/assets/screenshots/qreep-monitor.png)

#### Network

Wired networking, Wi-Fi, and Bluetooth share one practical surface.

![Qreep network controls](docs/assets/screenshots/qreep-network.png)

#### Update checker

The bar tooltip gives the quick answer:

![Qreep update checker tooltip](docs/assets/screenshots/qreep-upchecker-tt-v2.png)

The larger surface handles the less quick answer:

![Qreep update checker with Triage decisions](docs/assets/screenshots/qreep-upchecker-v3.png)

It also shows Triage decisions when they exist, and **Show in Triage** opens
the package triage window on the selected update.

### Larger shell surfaces

Some things are too large to pretend they are bar widgets:

- **KIP** — the launcher, command line, and local-AI prompt in one box;
- **Places** — a project page: where you left off, then open it where you want;
- **Orbit** — a keyboard-first radial launcher for the few things I open all the time, drawn from JSON;
- **Wallpaper** — the wallpaper picker for Unclaimed Bloom, with colour search;
- **Prism** — colour history, favourites, and palettes, fed by a picker and the clipboard;
- **Screenshot** — select a region, wait, then capture it;
- **Expose** — a searchable map of every workspace;
- **Clipboard** — clipboard history as a deck of cards;
- **Fast Password** — a quick password entry picker that authenticates first and only shows allowlisted entries;
- **Notifications** — transient popups and a grouped notification centre;
- **OSD** — quiet on-screen feedback for volume and other shell messages;
- **Polkit** — a Qreep-shaped authentication prompt, real when it owns the session and still demoable when it does not;
- **Timer** — a count-up/countdown panel;
- **Triage** — package inspection and decision notes for Arch maintenance;
- **Dashboard** — a larger surface for useful blocks and experiments;
- **Aegis** — system information and monitoring;
- **Bloom** — progress feedback for my Unclaimed Bloom tooling;
- **QyUI** — the settings window;
- **Displays** — monitors drawn to scale, dragged into place, saved as profiles;
- **QuestLog** — the quest journal: every project with an active quest, on one page;
- **Where was I?** — the last three projects and what each one waits for, shown after a break;
- **Doctor** — speaks up when something is wrong with the machine, and only then;
- **Backup** — how old the last Borg backup is, and how to get a file back;
- **City** — what goes on in the city on the wallpaper, and why it is green today;
- **Q-Hablo** — a French spelling game with lives, cows, and no guilt;
- **By my heart** — learn a text by heart while it fades, with a lector who reads along;
- **By my mind** — any Markdown file as a mind map;
- **Record** — screen recording of a region or a whole output;
- **Sound** — picks the default output and input;
- **Focus**, **Awake**, **Night light**, and **Schedule** — small helpers that keep
  popups quiet, the screen on, the evening amber, and all of it on time.

They live as their own modules. The bar is allowed to open them, but it is not allowed to adopt all of them.

#### KIP

KIP opens on `SUPER+SPACE` as an app launcher and turns into whatever the
input asks for: `/ask` and `/notes-ask` talk to a local model through
[Jarvis](tools/jarvis/README.md), `/fd`, `/rg`, `/browse` find files, `/win`
switches windows by live preview, `/keys` lists Hyprland binds, `/qreep` drives
Qreep's own IPC, and `/help` lists the rest. It has opinions in its status line.
They are mostly correct.

![KIP command list](docs/assets/screenshots/qreep-kip.png)

![KIP window switcher](docs/assets/screenshots/qreep-kip-win.png)

#### Places

Places shows where I was before I jump back in: what waits to be pushed, what the
quest is waiting for, how the year went, and the files I touched last. The rest is
one key away. Then it opens the project in an editor, superfile, or
a terminal. Folders,
USB drives, SMB shares, SSH hosts, calendar events, and Logseq TODOs can live
there too, all from one `~/.config/qreep/places.json`.

![Qreep Places](docs/assets/screenshots/qreep-places.png)

#### Orbit

A launcher shaped like a small solar system, for the short list of things I
open often enough to learn by route. The current node sits in the middle with
its items on a ring around it; a couple of letters go in or run one, and
parents shrink away behind you as you go deeper. Each tree is a JSON file in
`~/.config/qreep/orbit/`, and one file can pull in another. Places is for looking
at things first; Orbit is for already knowing what you want.

![Qreep Orbit](docs/assets/screenshots/qreep-orbit.png)

![Orbit three levels deep](docs/assets/screenshots/qreep-orbit-nested.png)

#### Wallpaper

A grid or list of wallpapers with previews and filtering by name, hex, or CSS
colour name. Picking one hands it to Unclaimed Bloom's `wallset`, which does the
actual theming; Qreep only does the choosing.

![Qreep wallpaper picker](docs/assets/screenshots/qreep-wallpaper.png)

#### Prism

Every colour I pick with `SUPER+P` or copy as `#hex`, `rgb()`, or `hsl()` lands
in a history, with the nearest CSS name. Favourites and palettes of colour
combos sit next to it, plus a hue ring for building harmonies.

![Qreep Prism colour history](docs/assets/screenshots/qreep-prism.png)

#### Triage

Arch package state before anything destructive: updates, orphans, deps, and
explicit installs, with each package's dependencies, what requires it, and a
decision (`keep`, `investigate`, `plan-remove`, `skip`) plus a note. It reads
the system and writes only its own notes; it removes nothing. It opens as a
full-screen page or a window; `Ctrl+Enter` swaps them.

![Qreep Triage](docs/assets/screenshots/qreep-triage.png)

#### Expose

Expose is a map: every workspace is a small copy of its screen, with each window in its real place and a real preview in it. Typing fades out what does not match, and nothing moves, so the map stays a map.

![Qreep Expose](docs/assets/screenshots/qreep-expose.png)

#### Clipboard

The clipboard history is a deck of cards, each drawn as what it holds: text, code, a colour, or an image. Typing searches, the keyboard does the rest.

![Qreep clipboard picker](docs/assets/screenshots/qreep-clipboard.png)

#### Fast Password

Fast Password asks through Qreep Polkit before the chooser opens, then shows only entries allowlisted in `~/.config/qreep/fast-password.json`.

#### Notifications

The notification centre groups notifications by application and keeps actions close enough to be useful.

![Qreep notification centre](docs/assets/screenshots/qreep-notification-center.png)

Popups stack under the bar, and a few apps get their own card: Hyprshot brings the screenshot along.

![Qreep notification popups](docs/assets/screenshots/qreep-notifications.png)

#### Polkit

The Polkit surface can register as the session authentication agent. If `hyprpolkitagent` is already there, Qreep politely loses and the demo command still opens the pretty part without touching root.

#### Dashboard

The dashboard gives larger blocks room to breathe without pretending they belong in a bar popup.

![Qreep dashboard](docs/assets/screenshots/qreep-dashboard.png)

#### Aegis

Aegis collects system, hardware, storage, memory, network, Borg, and Bloom information into one larger surface.

![Qreep Aegis system surface](docs/assets/screenshots/qreep-aegis.png)

#### QuestLog

The quest journal: one page, a card per project, and as little text as it can get
away with. The wave is the quest; the glowing dot is where it got stuck, or, on good
days, where it is.

![Qreep quest journal](docs/assets/screenshots/qreep-questlog.png)

#### Q-Hablo

A French game for someone who can read the word but not spell it: hangman, puzzles,
flashcards, short stories. The cows are the lives. There is no timer and no guilt.

![Q-Hablo hangman](docs/assets/screenshots/qreep-hablo.png)

#### By my heart

For learning a poem, a speech, or a very long joke. The text sits on a drum and fades as
I get to know it: half the words, first letters, first words, nothing. A lector can read
it, wait for me to repeat it, or speak along with me. A small plant grows next to every
text, and it never wilts.

![By my heart, with half the words gone](docs/assets/screenshots/qreep-bymyheart.png)

`bymyheart notes.md` puts any Markdown file on the same drum, only to read.

#### By my mind

`bymymind notes.md` draws a Markdown file, or a Logseq page, as a mind map. Headings become
branches, and small HTML comments in the file say what starts open or which side it goes.
It has search, a zen mode, and no editing: `e` opens nvim, and the map is back when nvim closes.

![By my mind, showing its own README](docs/assets/screenshots/qreep-bymymind.png)

The two know each other. In a file, `m` jumps from the drum to the map and back, at the
place I was reading.

#### QyUI

The settings window. It owns no settings, it only knows where they live:
`~/.config/qreep/settings.json`.

![Qreep settings window](docs/assets/screenshots/qreep-qyui.png)

### A clock that became a calendar

The clock popup grew into a full-screen calendar page with the month, the chosen day as a line of hours, the weather, local events, Google Calendar and Outlook/Microsoft calendar pulls, reminders, event dots, next personal-event hints, and change feedback.

This was not necessarily the plan. It is, however, useful.

![Qreep calendar](docs/assets/screenshots/qreep-calendar.png)

### Unclaimed Bloom

Qreep also listens to my [Unclaimed Bloom](https://github.com/Praczet/unclaimed-bloom) tooling and shows progress while the desktop changes its clothes.

![Qreep Bloom progress card](docs/assets/screenshots/qreep-bloom-progress.png)

## The rules, approximately

Qreep follows a few practical rules:

- useful before universal;
- understandable before clever;
- personal before configurable for every hypothetical computer;
- small controls may live in the bar;
- larger surfaces must earn their own space;
- animations are welcome, provided they do not make the desktop drunk;
- learning is part of the purpose;
- the repository is allowed to grow, but not into a framework with feelings.

## Current condition

Qreep is alive, used, and still changing.

It is a personal configuration rather than a polished drop-in product. You are welcome to inspect it, borrow ideas, reuse pieces, or adapt it to your own desktop. Running the whole thing unchanged may also import several assumptions about my monitor layout, scripts, backups, calendars, and tolerance for animated details.

That seems unfair to both of us.

## Start

Qreep runs from the repository through a symlink, and Quickshell reloads it on every
save, so edits are live at once. Including the broken ones:

```bash
ln -s ~/Development/Hyprland/quickshell/Qreep ~/.config/quickshell/qreep
```

Install the helper scripts, `triagectl`, and the calendar user units:

```bash
scripts/install
```

That does not cover everything. The Fast Password helpers and their Polkit
policy, `jarvis`, `kip`, and the `q-hablo-*` scripts are installed separately; their
docs say how.

Run Qreep:

```bash
quickshell -c qreep
```

For relaunching during development without accidentally spawning another copy:

```bash
quickshell -c qreep --no-duplicate
```

It leans on other tools, mostly the obvious ones: Hyprland, `clipvault`,
`wl-clipboard`, `kitty`, `superfile`, `hyprpicker`, `grim` and `slurp`,
`wf-recorder`, `hyprsunset`, `borg`, `sqlite3`, `ripgrep` and `fd`, `udisks2` and `gvfs`,
`pandoc` for the two Markdown pages, `mpv` and Pocket TTS for the lector, and Ollama for KIP's
local-AI side. A missing one breaks its own feature, not the shell.

## The qreep command

`scripts/install` puts `qreep` in `~/.local/bin`:

```bash
qreep list                         # every command Qreep has right now
qreep list timer                   # one part, explained
qreep doctor                       # a name alone opens or closes it
qreep timer startCountdown 5m tea  # a name, a command, its arguments
```

Tab completes all of it in zsh, pill names included. That needs
`~/.config/zsh/completions` in `fpath` before `compinit`.

## For keybinds and scripts

Everything `qreep` does is Quickshell IPC, and the short form works in a keybind too:

```bash
qreep bar setMode collapsed        # or reserved, overlay
qreep kip toggle
qreep orbit toggleWith app
qreep prism pick
qreep focus start 50m "EOS"
qreep osd showMessage "Qreep lives, somehow" 3000
```

The long form needs `-c qreep`. Without it Quickshell looks for a config called
`default`, finds nothing, and says so:

```bash
quickshell -c qreep ipc call qreep-kip toggle
```

## Where things live

```text
shell.qml                  top-level shell entry

modules/bar/               the bar
modules/bar/features/      bar-owned pills, services, and popups

modules/aegis/             system dashboard
modules/awake/             keeps the screen awake on request
modules/backup/            the Borg backup page
modules/bloom/             Bloom progress surface
modules/bymyheart/         learning a text by heart, and reading Markdown
modules/bymymind/          a Markdown file as a mind map
modules/bymysoul/          diagrams, written as text
modules/qookbook/          your recipes on shelves, a week of meals, its shopping list, and new recipes from a link, a pasted text or your memory
modules/city/              the city on the wallpaper, and why it looks like that
modules/clipboard/         clipboard picker
modules/dashboard/         dashboard engine and surface
modules/displays/          monitor layout window
modules/doctor/            says when something is wrong with the machine
modules/expose/            map of all workspaces
modules/fastpassword/      Polkit-gated password picker
modules/focus/             a countdown that keeps popups quiet
modules/hablo/             Q-Hablo, the French game
modules/kip/               launcher, slash commands, local-AI prompt
modules/nightlight/        remote for hyprsunset
modules/notification/      notification server, popups, and centre
modules/orbit/             radial launcher drawn from JSON
modules/osd/               on-screen display
modules/places/            project pages and other places
modules/polkit/            Polkit auth prompt and demo surface
modules/prism/             colour history, favourites, palettes
modules/questlog/          quest journal
modules/qyui/              settings window
modules/record/            screen recording
modules/resume/            "Where was I?"
modules/schedule/          timed changes, such as the night light
modules/screenshot/        delayed region screenshots
modules/sound/             output and input picker
modules/timer/             timer and countdown panel
modules/triage/            Arch package triage
modules/wallpaper/         wallpaper picker for Unclaimed Bloom

components/                shared UI pieces
core/                      shared shell machinery
theme/                     public theme entry point and tokens
scripts/                   helpers and user services
tools/backup/, tools/doctor/, tools/resume/   the checks behind those pages
tools/bymyheart/           texts, audio, and Markdown for By my heart
tools/bymymind/            turns a Markdown file into a tree
tools/bymysoul/            reads a diagram and puts everything in its place
tools/qookbook/            reads a recipe page and makes a draft of it; keeps the meals and the shopping list
tools/attention/           lets a dev server put a dot on its workspace
tools/jarvis/              KIP's local-AI backend
tools/kip/                 `kip`: one-line memories into Logseq
tools/triagectl/           Triage's Rust helper
```

## Documentation

This README is the lobby, not the municipal archive.

For the longer map — module inventory, theme notes, IPC details, layer rules, calendar setup, and the things future Adam will need after pretending he remembers everything — see [`README_when_bored.md`](README_when_bored.md).

## Why “Qreep”?

Because it is odd, small, memorable, slightly cursed, and somehow became mine.

## License

Qreep is free software licensed under the GNU General Public License
version 3 or later (`GPL-3.0-or-later`). See [LICENSE](LICENSE).
