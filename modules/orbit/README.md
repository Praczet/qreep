# Orbit

A keyboard-first launcher shaped like a small solar system. One JSON file is
one tree: the current node sits in the middle, its items sit on a ring around
it. It is for a small hand-picked menu you learn by route. For "I know the name
of the thing", KIP is right there.

![Orbit's top ring, with a node selected](../../docs/assets/screenshots/qreep-orbit.png)

It is drawn as a small solar system rather than a diagram: faint stars that
twinkle in three layers, two slow clouds in the accent colours, the current node
as a sun with a breathing corona, and its items as planets strung on a soft
thread: a closed curve through their centres, redrawn every frame, so it moves
with them.
The planets sit a little in or out of the ring (by the golden angle, so no two
neighbours match), differ a little in size, and float, each on its own beat. The
selected one grows and glows, its neighbours slide aside to make room, and a
beam of light runs to it from the sun. The beam is a rope: when the selection moves,
its base at the sun turns at once while the tip still drags from the old planet,
so it bends, then the tip swings over, overshoots and settles straight. There are no spokes. On arrival the ring sweeps round while the planets grow out of the sun,
so they spiral out. Typed letters shrink the planets that no longer match, so the
ones left are easy to see. All of it is in `OrbitSky`, `OrbitCorona`,
`OrbitBand`, `OrbitBeam` and `OrbitNode`, with the tokens at the end of
`OrbitTheme.qml`; the layout and the keys did not change.

Going inside a node moves it to the middle while its siblings shrink into the
parent, which stays as a faint dot, lower-left. Older parents curl away behind
it, smaller and fainter, up to four in all. Its children then grow out of it. A thin line joins every visible node to its parent and follows them as they
move. Keys do not wait for any of this, so a fast route still lands correctly.

![Inside a node, with its parent left behind as a faint dot](../../docs/assets/screenshots/qreep-orbit-inner.png)

## Try it

```bash
mkdir -p ~/.config/qreep/orbit
cp modules/orbit/examples/mox.json ~/.config/qreep/orbit/mox.json
quickshell -c qreep ipc call qreep-orbit toggleWith mox
```

## IPC

```bash
quickshell -c qreep ipc call qreep-orbit showWith mox       # or an absolute path
quickshell -c qreep ipc call qreep-orbit toggleWith mox     # another name switches file
quickshell -c qreep ipc call qreep-orbit hideMe
quickshell -c qreep ipc call qreep-orbit state
```

Do not rename `showWith` to `show`. The quickshell CLI reads that word as its
own `ipc show` command and rejects the argument.

Qreep sets no keybinding. Adam's Hyprland `binds.lua` has `SUPER+CTRL+SPACE` run
`toggleWith app`; bind whichever file you want to open first.

A small file can have its own binding and still be pulled into a bigger tree with
`itemsSource`. Orbit opens with the first item selected, so the top of `items` is
the fastest thing in the file: bind `toggleWith download` to `SUPER+D`, and
`SUPER+D`, `Enter` runs the first item. Everything else is still a letter away.

## Keys

| Key | What it does |
| --- | --- |
| Letters | Match the start of a name or label, or a pinned key. One match left: go inside it, or run it when it has no items. Several: they stay, the rest shrink, and the one whose key you typed is selected for `Enter` |
| `Tab` / `Shift+Tab` | Clockwise / anticlockwise around the ring; while typed letters leave a few planets, only around those |
| `Enter` / click | Run the action, or go inside when there is none |
| `Backspace` | Clear typed letters, then go up |
| `Esc` | Clear typed letters, then go up, then close |
| `Ctrl+Esc` | Close, however deep you are |
| `F1` | Debug panel: the selected and current node, and which file each came from |

Click the centre to go up, or a parent to jump back to it. Click outside to close.

`F1` answers "what was this planet again, and which file did it come from?",
which turns out to be a real question after a week.

![F1 debug panel next to the ring](../../docs/assets/screenshots/qreep-orbit-debug.png)

## JSON

The file lives at `~/.config/qreep/orbit/<name>.json`. It is watched, so a saved
edit shows up at once and puts you back at the top. Every node, the top one
included, takes these fields:

| Field | Meaning |
| --- | --- |
| `name` | Full name, shown next to the node and under the centre when selected. Falls back to the app's name |
| `text` | Circle label and what you type. Defaults to the first two letters of `name` |
| `icon` | Themed icon name, or a path starting with `/` or `~/`. Beats `text` on the circle |
| `iconFill` | `true` makes the icon fill the whole circle, clipped round. Suits round art and solid square tiles; a shape on a transparent background loses its corners |
| `iconZoom` | With `iconFill`: enlarge the icon before clipping, for a tile with transparent margins. `1.15` crops a tile that fills 87% of its file to the edge. Default `1` |
| `key` | Pins what you type. Typing it always selects this node, so a new neighbour cannot change its route; names that start the same way stay on the ring until you type further or press `Enter` |
| `items` | Child nodes |
| `itemsSource` | Another Orbit file whose `items` go under this node, after any local `items`. Same path rules as `showWith` |
| `doc` | A file. The node opens into every app that can open it, default first, then nvim, Folder, Terminal, and Copy path. Any `items` come first |
| `itemsFrom` | `{ "exec": [...] }` or `{ "ipc": [...] }`: run it when Orbit opens and use the nodes it prints as children, after `items`, `itemsSource` and `doc`. See below |
| `active` | `true` draws a halo round the node: the current choice among its siblings, such as the default audio output |
| `app` | Desktop entry id. Also supplies the name and icon |
| `exec` | Argv array, no shell. An argument that starts with `~/` is expanded |
| `ipc` | Qreep IPC, for example `["qreep-aegis", "toggle"]` |
| `delay` | Milliseconds to wait before running the action, for things that look at the screen, like a colour picker |

A sub-ring is just a node with `items`. This one opens one folder three ways:

```json
{
  "name": "Downloads",
  "icon": "folder-download",
  "key": "w",
  "items": [
    { "name": "Terminal", "icon": "utilities-terminal", "exec": ["kitty", "--directory", "~/Downloads"] },
    { "name": "Thunar", "icon": "org.xfce.thunar", "exec": ["thunar", "~/Downloads"] },
    { "name": "Superfile", "text": "Sf", "exec": ["kitty", "spf", "~/Downloads"] }
  ]
}
```

A node with an action and items runs on `Enter` and opens on its letters. A node
with neither just gets selected, so a read-only diagram works. The actions are
checked in the order `app`, `exec`, `ipc`; the first one set wins.

A node with `itemsSource` keeps its own `name` and `icon`, and borrows the other
file's when it has none. A file works on its own and pulled into another one.
Every file is read when Orbit opens and watched while it stays loaded. A missing
or broken file, or a loop of files, breaks only the node asking for it; select
that node to see why.

On a `doc` node, `Enter` goes inside and `Enter` again opens it with the default
app, because the first circle is selected. The lookup runs when Orbit opens, and
there is no type-specific list to maintain. Two apps with the same first letters
(E-book editor, E-book viewer) cannot be told apart by typing; use `Tab`.

### itemsFrom

A node whose children come from a program instead of a file. It takes the
same two words as an action: `exec` runs a program (argv, no shell, `~/`
expanded), `ipc` calls this Qreep.

```json
{ "name": "Audio output", "icon": "audio-speakers",
  "itemsFrom": { "ipc": ["qreep-sound", "orbitOutputs"] } }
```

The program prints JSON: an array of nodes, or one node whose `items` are
used. Those are ordinary nodes, with `exec`, `ipc`, `app`, `items`, `icon`,
`active` and the rest:

```json
[
  { "name": "USB Headphones", "icon": "audio-headphones", "active": true,
    "ipc": ["qreep-sound", "setOutput", "53"] },
  { "name": "Built-in", "icon": "audio-speakers", "ipc": ["qreep-sound", "setOutput", "60"] }
]
```

Rules:

- It runs fresh every time Orbit opens. Nothing is polled or cached between
  opens.
- It gets `feedTimeout` (2 s) in `OrbitTheme.qml`. Orbit draws nothing until
  every lookup answers, so a slow feed delays the whole ring by that much.
- A non-zero exit, a timeout, or output that is not the right JSON breaks only
  that node. Select it to see why.
- What a feed prints cannot use `itemsFrom` itself; it is removed. No chains,
  no loops, no surprise fork bombs.
- F1 shows a node's `itemsFrom` and marks children it printed.

Any program can be a feed. `ipc` is just shorter for Qreep's own, because Orbit
knows its own pid and the JSON file does not.

A ring node with items has a small faint circle peeking out from behind it.

Icon nodes get a small badge saying what to type, because a folder picture is
not much of a hint. The same letters are marked in the planet's name ("Do<u>w</u>nloads"),
so you can see which planet a letter will select. A letter the name does not hold
is left to the badge.

## Layer rule

The surface is a full-screen layer in namespace `qreep-orbit`. For the blurred
backdrop in the screenshots:

```lua
hl.layer_rule({
    name = "layerrule-qreep-orbit",
    match = { namespace = "qreep-orbit" },
    blur = true,
    ignore_alpha = 0.1,
})
```

## Not built yet

- Organic placement.
- Arrow keys.
- Validating a file when it loads. Broken JSON and a missing file show an error,
  but a malformed `exec` only complains when you run it.

Orbit only reads its files. It writes nothing but the processes it launches.

## How the motion works

The ring turns slowly while Orbit is open. Set `ringRotationEnabled` to `false`
in `OrbitTheme.qml` to stop it, or change `ringRotationSeconds` for the speed.
Keys and Tab order are unaffected; only the place on screen drifts.

A ring leaves the selected node, thinning and fading as it grows, and the next
one follows when it is gone. Set `selectionRippleEnabled` to `false` for a plain
circle around the node instead; the other `selectionRipple*` values set the speed,
final size, thickness, and how many rings are in flight.

`OrbitLayout.scene()` is a pure function: tree position in, target for every node
out. Each node keeps one `OrbitNode` for the life of the panel and animates to
its target from wherever it currently is. Timing lives in `OrbitTheme.qml`. Keep
it that way; per-transition animation scripts are how this gets unreadable.
