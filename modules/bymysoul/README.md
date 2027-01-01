# bymysoul

Diagrams, written as text. You write in the editor; this draws them, and puts everything in its place.

A diagram is a `bymysoul` code block in any Markdown file, so a recipe keeps its process beside its ingredients, and every other
program still shows readable text.

## The least you can write

```bymysoul
start -> process -> done
```

## Open one

- `bymysoul notes.md` in a terminal
- `bymysoul "Beef goulash"`: a Logseq page, by its name
- `quickshell -c qreep ipc call qreep-bymysoul read /absolute/path.md`
- KIP, "By my soul: a file's diagrams": the last file again. The first time, this page; `Tab` goes through its diagrams.

## A bug on Friday

```bymysoul
(A bug) -> {Does it hurt today?}
{Does it hurt today?} -yes-> [Fix it now]
{Does it hurt today?} -no-> {Five minutes?}
{Five minutes?} -yes-> [Fix it now]
{Five minutes?} -no-> [Write it down] -> (Monday)
```

## What becomes what

| You write | You get |
| --- | --- |
| `Boil it` or `[Boil it]` | a step |
| `(Serve)` | a start or an end |
| `{Is it soft?}` | a question |
| `[(Orders)]` | data, such as a table |
| `a -> b -> c` | arrows |
| `a -yes-> b` or `a -> b : yes` | an arrow that says something |
| `onion ~> stew` | added **while** the other one runs: it falls into it, and that step becomes longer |
| `[Simmer \| 2 h]` | how long it takes |
| `soft: {Is it soft?}` | a short name, so you can say `soft` from then on |
| `lane Kitchen` | a lane. What you explain below it, stands in it |
| `# a remark` | nothing |

The same words are the same element, so names are only needed when you are tired of typing, or want to say where something goes.

## Beef goulash

```bymysoul
lane Board
beef:   [Dry and cut the beef, flour it]
veg:    [Chop onion, garlic, carrot, pepper]
lane Pan
brown:  [Brown the beef in batches]
onion:  [Fry the onion, garlic at the end | 10 min]
lane Pot red
stew:   [Simmer with water and spices | 2 h]
soft:   {Is the meat soft?}

beef -> brown -> stew -> soft
brown -> onion
veg -> onion
onion ~> stew : with the carrot
veg ~> stew : pepper and salt, after 1 h
soft -no-> [Simmer longer | 15 min] -> soft
soft -yes-> [Thicken with flour, water] -> (Serve)
```

## Looks

Between brackets after a name, as many as you like: `start[bare, strong, red]: (A bug)`.

- `bare`: only the words, without a box
- `strong`, or `star` as in bymymind: bigger, and it stands out
- `red`, `orange`, `yellow`, `green`, `teal`, `blue`, `purple`, `pink`. A lane takes one too: `lane Pot red`
- `data`, `file`: the shape

Without a colour a lane has its own, and without lanes the colours go from your accent along the wheel, in the order you read.

## Places

Columns are the order, from left to right. Rows are chosen so that arrows stay straight, do not cross, and never go through a box.
When you know better, you win:

- One element: `bad: { above ok }`, or `below`, `left of`, `right of`. Only that one moves; where it lands the others make room
- All of them: a `place` part, in which a word is an element and a dot is an empty place. The same name twice in a row makes it longer

An element never leaves its lane. What cannot be done is told at the bottom of the page.

## Login

```bymysoul
lane Browser blue
form:  [Login form]
bad[red]:    [Wrong name or password]
home[green]: (Home page)
lane Server teal
check: [Check the input]
ok:    {Is the password right?}
sess:  [Start a session]
lane Database purple
user:  [(Find the user)]
save:  [(Sessions)]

form -> check -> user -> ok
ok -no-> bad
ok -yes-> sess
sess -> home
sess -> save
bad -> form : try again

place
form  .      .     bad  .     home
.     check  .     ok   sess  .
.     .      user  .    .     save
```

## Keys

- **Arrows** or `h` `j` `k` `l` walk from element to element; what you are at, and what it is joined to, stays bright
- A click on an element goes there; `f`, or a click beside everything, is the whole diagram
- **Tab** the next diagram of the file, `Shift+Tab` back
- `t` is the table of contents: a diagram of the diagrams, each box with the real one in small, in the order of the file. Arrows walk, `Enter` or a click flies into it, `t` or `Esc` goes back
- `c` the code beside the diagram, with the line you are at marked. It is remembered, here, in bymymind and in bymyheart
- `e` nvim, at this diagram; close it and the page is back, with your changes
- `m` the whole file in bymymind. There, and in bymyheart, a round icon beside the code opens the diagram
- **Drag** moves, the wheel zooms
- `F1` the keys, `Esc` closes

## Inside

- `tools/bymysoul/bymysoul` finds the blocks of a file and prints them as JSON; `soul_reading.py` knows the language,
  `soul_places.py` chooses a row and a column for everything, and `soul_diagram.py` is the two together
- `components/QyDiagramLayout.qml` turns those into pixels, when it knows how wide the words are, and finds the way of each arrow
- `components/QyDiagram.qml` draws it, with `QyDiagramBox.qml` and `QyDiagramArrow.qml`. They know nothing about this page, so others
  can show a diagram too
- `tools/common/colours.py` and `components/QyHues.qml` are the colours, shared with bymymind
- `components/QyDiagramStage.qml` is the eye: walking, dragging, the wheel. `QyDiagramView.qml` is a diagram that opens from a round
  icon, in bymymind and bymyheart
- `ByMySoulAtlas.qml` is the diagram of the diagrams
- `ByMySoulBody.qml` is the page and its keys; `QyDiagramDesk.qml` in `components/` puts the code beside a diagram

## Not here yet

- A `style` part: how all questions look, or one element, in one place
- Colours in the code, here and in nvim
- A picture for Logseq
- Drawing with the mouse
