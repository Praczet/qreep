# Places

The project page. Pick a project and see where you were: what waits to be
pushed, what the quest is waiting for, how the year went, and the files you
touched last. Then open it in your editor, or
drop into superfile or a terminal.

It used to show everything it knew. Now it shows what you came for, and the
rest is one key away.

It replaces `~/.local/bin/places-rofi` for projects. Rofi can only show a
list of strings; this one can show a list of strings *and* their problems.

Top-level shell module, opened by IPC and `SUPER+grave`. No bar button.

## Config

`~/.config/qreep/places.json`. The file is watched, so edits show up on the
next look without restarting Qreep. Minimum per project: a name and a path.

```json
{
  "defaultEditor": "nvim",
  "fileManager": { "command": ["spf", "{path}"], "terminal": true },
  "editors": {
    "nvim": { "command": ["nvim", "{path}"], "terminal": true },
    "code": { "command": ["code", "{path}"] }
  },
  "groups": [
    {
      "name": "Work",
      "projects": [
        {
          "id": "acme",
          "name": "Acme API",
          "path": "~/Development/work/acme-api",
          "iconName": "folder-code-symbolic",
          "editor": "nvim",
          "pinned": ["docs/DESIGN.md"],
          "links": [{ "name": "Documentation", "path": "~/Documents/Projects/acme" }]
        },
        { "name": "Scratch", "path": "~/Development/scratch" }
      ]
    }
  ]
}
```

| Field | Meaning |
| --- | --- |
| `name`, `path` | Required. `~` is expanded. |
| `id` | Stable key; defaults to the name. |
| `iconName` | Icon theme name, or a path to an image (`/…`, `~/…` or `file://…`, usually an SVG). A name is looked up in the Qt icon theme, then in `~/.local/share/icons/ADArtWork/scalable/apps/` (`PlacesTheme.iconFallbackDir`); a path is used as is. Either way the icon is tinted to the text colour, so a colourful SVG comes out as a one-colour shape, unless `tint` is `false`. |
| `tint` | `false` shows the `iconName` icon in its own colours. Default `true`: tinted like the text. |
| `icon` | Nerd-font glyph when there is no icon file. Otherwise the first letter. |
| `editor` | Per-project editor key from `editors`; else `defaultEditor`. |
| `description` | One line under a place's name, or under a project without git. Without it a project uses the first paragraph of `README.md`, else of `AGENTS.md`, else nothing. |
| `pinned` | Extra files, relative to the project. |
| `links` | Related folders, opened in the file manager. |
| `enabled` | `false` hides the project (or a whole group) without deleting it. Missing means on. |

`{path}` is the file or folder being opened. Commands with `"terminal": true`
run in Qreep's terminal (`QreepTheme.terminal`, kitty) in the project folder.

## Places and blocks

A group can hold `"places"` next to (or instead of) `"projects"`. A place is a
page made of blocks and needs no folder; give it a `path` and it also gets
Folder / Terminal buttons. Projects take `"blocks"` too: they show up after
the file list. Every block takes `"enabled": false` and an optional `"title"`.

```json
{ "name": "Places", "places": [ {
    "id": "home", "name": "Home", "icon": "󰋜",
    "description": "Admin, notes, and the apps I actually open.",
    "blocks": [
      { "type": "apps", "items": ["zen", "slack", "kitty"] },
      { "type": "documents", "title": "Admin papers", "items": ["~/Documents/Admin/tax.pdf"] },
      { "type": "folders", "items": [{ "name": "Notes", "path": "~/Notes" }, "~/Downloads"] }
    ] } ] }
```

| Block | Items | Enter / click |
| --- | --- | --- |
| `apps` | desktop entry ids (`zen`, `org.gnome.Calculator`, `.desktop` optional) | launch (Terminal=true apps run in kitty) |
| `documents` | paths, or `{ "name", "path" }` | Open with chooser; documents and images put "default app" first |
| `folders` | paths, or `{ "name", "path" }` | folder chooser: superfile, terminal here, broot, Thunar, copy path |
| `folder` | none; `"path"`, `"sort"` (`name` / `modified`), `"limit"`, `"hidden"` | lists the folder's contents, subfolders first; folder chooser or Open with |
| `usb` | none | Open (mounts if needed, superfile), Terminal, Thunar, Mount / Unmount, Eject (unmount + power off) |
| `smb` | `"shares": [{ "name", "url": "smb://host/share", "user", "domain" }]` | Open (mounts if needed, superfile), Terminal, Mount / Unmount, Change / Forget password |
| `ssh` | none (every `~/.ssh/config` host), or host names / `{ "name", "host", "user", "port" }`; `"exclude"` | a terminal running `ssh <host>` |

`ssh` without items reads `~/.ssh/config` (watched): wildcard patterns and
git forges (`User git`, github / gitlab / bitbucket / codeberg) are skipped,
since they give no shell. ssh itself still reads the config, so a listed
host only needs its name.
| `calendar` | none; `"days"` (default 2), `"limit"` (default 10) | opens the event page (Google events have one) |
| `todos` | none; `"states"` (default NOW, DOING, TODO, LATER), `"limit"` | KIP's markdown chooser: Logseq page, nvim at the line, Vivify, By my heart |

`calendar` reads the same files as the bar clock: repo `events.json`,
`~/.cache/qreep/calendar/events.json` (Google) and `microsoft-events.json`.
Events that already ended or were cancelled are skipped; the list groups by
Today / Tomorrow / day. `todos` runs `rg` over the Logseq graph
(`KipTheme.logseqGraphDir`, journals and pages) for `- TODO` style lines,
NOW/DOING first, newest journal first; read-only, ticking them off stays in
Logseq. Both follow their data while Places is open.

Paths are absolute, `~/…`, or relative to the entry's own `path`. Blocks fill
two columns masonry-style: each goes to the shorter column (heights estimated
from contents), in config order. `"wide": true` gives a block the full width
and starts a fresh pair of columns below it. `"hideWhenEmpty": true` hides a
live block while it has nothing to show; `usb` does that by default. `apps`
blocks always come first, as a row of icons under the numbers.

Under a place's name are its numbers: shares mounted, servers up, events left
today and the next one with a time, open todos, drives plugged in. The top
right corner holds the four projects with the newest commits, each with its last
13 weeks as a wave. They share one scale, so the widest wave is where the work
went; click one to go there. A window too narrow for both keeps the numbers.

Servers and shares have a light: green is up or mounted, a ring is not. For a
server that is one TCP connect to its ssh port when Places opens (address and
port from `ssh -G`, no login). Addresses show for the row you are on. A folder
listing stands in two columns; one longer than its `limit` ends in "and N more",
which opens the folder. Blocks are numbered in reading order for `Alt+1`…`Alt+9`
(a project's five file tabs first), and Tab walks them after the buttons. In an
apps row ←→ move along it and ↑↓ change block. `smb` mounts through GVFS (`gio mount`). The password lives only in GNOME
Keyring, under `service=qreep-places-smb url=smb://host/share/`
(`secret-tool lookup service qreep-places-smb url …` shows it, `Forget
password` deletes it). With no saved password, gio gets no input, so a login
GVFS saved itself still works; if the server asks anyway, Places shows a
password dialog. The password reaches `sh` and `secret-tool` on stdin, never
on a command line, and never touches places.json or a log.

Nothing else is planned right now; an unknown type says so on the page.

## A project's page

* **Name, branch, clean or not.**
* **Numbers**: commits to push, commits to pull (only when there are any), quests
  waiting for someone, time since the last commit. A number that does not apply
  is left out: no remote branch, no "0 to push".
* **The year**: every week is one swing of the wave, busy weeks swing wider. Point
  at a week for its date and count. The height follows the square root of the count,
  so one mad week does not flatten the rest.
* **The quest**: the one updated last, with the same wave as the bar. It comes from the
  QuestLog module; click or `Enter` opens the journal there.
* **One file list** with tabs: Changed, Pinned (`README.md`, `AGENTS.md`, `CLAUDE.md`,
  `docs/ai/CURRENT.md` when present, plus your `pinned`), Recent (`fd
  --changed-within 14d`, which honours `.gitignore`), Docs (`docs/`, two levels
  deep, `.md`, `.txt`, `.pdf`, `.html`, newest first) and Commits. It has as many
  rows as fit, between `minListRows` and `maxListRows` in `PlacesTheme.qml`.
* **One line of facts**: files, lines and main languages (`tokei`), commits.

In the list on the left, an amber dot means a quest there waits for someone.

## Cost

Opening runs one short `sh` with a few `git` calls per project. The
detail read (git log, status, `fd`, `tokei`) runs only for the selected
project, after the selection has settled for 120 ms, so arrowing through
the list does not fork a small army. `tokei` results are cached per project
until Qreep reloads.

## Where you were

Places opens where you closed it: the same project, and the same file, tab or
button. A file is found again by its path, so it stays selected when the list has
changed order meanwhile. If it is gone, the row in its place is selected.
`showWith` and `showProject` go where they are told.

The spot is kept in `~/.local/state/qreep/places-last.json`: ids and paths only.
Delete it to start at the top.

## Keys

| Key | Action |
| --- | --- |
| type | filter by name, id, group, path |
| `↑` `↓` `PgUp` `PgDn` | move |
| `Tab` / `Shift+Tab` | move through the buttons, then the file tabs or blocks that have something, then around again; from the first button, `Shift+Tab` is the quest |
| hold `Ctrl` or `Alt` | show the shortcuts that use it |
| `Enter` | run the highlighted button (the editor, unless you tabbed) |
| double click | open in the project's editor |
| `Ctrl+Enter` | full-screen page, or back to a window; remembered |
| `Ctrl+E` | open in the other editor |
| `Ctrl+O` | file manager |
| `Ctrl+T` | terminal in the project folder |
| `Ctrl+R` | re-read everything |
| `Ctrl+/` | find anything clickable on this page (fuzzy); the list you were in ranks first; `↑↓` next match, `Enter` open, `Esc` back |
| `Ctrl+1` … `Ctrl+9`, `Ctrl+0` | select the 1st … 10th entry in the list, places and projects alike |
| `Alt+F` | into the file tab on show; again, or `←` `→`, for the next tab that has something |
| `Alt+1` … `Alt+9` | a project's Changed, Pinned, Recent, Docs, Commits, then its blocks; a place's blocks |
| in a list: `↑` `↓` / `←` `→` | move between files / to the next tab or block |
| in a list: `Enter` | "Open with" chooser for a file; `git show` in a terminal for a commit |
| in a folder's list: `↑` on the first entry | the "and 14 more" line, so `Enter` opens the folder; `↓` past the last entry gets there too |
| in a list: `Esc` | back to the project list (typing does that too) |
| `F1` | shortcuts sheet |
| `Esc` | close the sheet, clear the filter, then close |

Clicking a file opens KIP's "Open
with" chooser with KIP's file actions (`KipTheme.fileActions`): nvim first,
Vivify and By my heart for markdown, then the default app, its folder in superfile, a terminal in
its folder, its folder in Thunar, and copy path. The panel behind the chooser is blurred.
The order is decided in three steps: an extension guess right away
(documents and images: their app first), then `xdg-mime` a moment later
(text types such as `.conf`, `.log` or JSON: nvim first; anything else: its
every app whose desktop entry lists the type, the default first and marked
so, each launched with `gio launch <app.desktop> <file>`), and
finally whatever you picked last for that file type goes on top. The
chooser shows two groups: "Open with" (the apps) and "Actions" (nvim, Vivify, By my heart,
folder in superfile, terminal there, Thunar, copy path). Text files list Actions first,
everything else Open with first; a remembered choice brings its group up.
Only the default app (and a remembered one) gets a number key; the other
"can open it" apps are reached with the arrows, so nvim and the actions keep
low numbers. Those
choices live in `~/.local/state/qreep/places-openers.json` (extension, or
mime type for files without one -> option id); delete a line to forget it.
`1`–`9` or `↑↓` + `Enter` pick, `Esc` cancels. Copy path keeps Places open;
everything else closes it.

## IPC

```bash
quickshell -c qreep ipc call qreep-places toggle
quickshell -c qreep ipc call qreep-places showMe
quickshell -c qreep ipc call qreep-places hideMe
quickshell -c qreep ipc call qreep-places refresh
quickshell -c qreep ipc call qreep-places toggleMode   # window <-> page, remembered as places.mode
quickshell -c qreep ipc call qreep-places showWith acme   # open with the filter typed
quickshell -c qreep ipc call qreep-places showProject acme   # open with that project selected
quickshell -c qreep ipc call qreep-places state
```

## KIP

KIP's `/p acme` lists the same projects (same service)
and opens Places on one; Ctrl+Enter there opens its editor.
`/ssh` lists the hosts of the ssh blocks (`sshHosts` on the service) and
connects with `kitten ssh`, like Enter on an ssh row. Hosts that
`~/.config/kitty/ssh.conf` paints with a scheme named `*Prod*` (a `hostname`
block, matched like kitty does) show a red name and `prod` in both.

## Files

* `Places.qml` - controller: IPC, open state, service, lazy panel on the focused monitor.
* `PlacesService.qml` - config, summaries, details, README watching, launching.
* `PlacesBody.qml` - search, list, choosers, keys; the same in the window and on the page.
* `PlacesWindow.qml` - a normal Hyprland window, title `Qreep Places`.
* `PlacesPanel.qml` - the full-screen page, layer `qreep-places`.
* `PlacesProjectRow.qml` - one list row with its group header.
* `PlacesDetail.qml` - the right pane: layout, keyboard focus, find on page.
* `PlacesTop.qml` - name, numbers, the year and the quest.
* `PlacesYear.qml`, `PlacesRecent.qml`, `PlacesWave.qml` - the year, the latest projects, and the line both draw.
* `PlacesFiles.qml` - the file list with its tabs.
* `PlacesBlock.qml`, `PlacesSection.qml`, `PlacesFileRow.qml` - a block, its heading, its rows.
* `PlacesActionButton.qml`, `PlacesKeyCap.qml`, `PlacesIcon.qml` - small parts.
* `PlacesNumbers.qml` - the arithmetic, tested in `tests/tst_places_numbers.qml`.
* `PlacesTheme.qml` - sizes, limits, colors, config path.

## Not yet

* Questlog as a dashboard block.
