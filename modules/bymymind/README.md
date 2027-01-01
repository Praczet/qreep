# bymymind

A Markdown file as a mind map. You write in the editor; this is for seeing it.

## Open one <!-- map: open -->

- `bymymind notes.md` in a terminal
- `bymymind "Where Everything Lives"`: a Logseq page, by its name
- KIP, Places and Orbit: "By my mind" in the menu of a Markdown file
- `quickshell -c qreep ipc call qreep-bymymind read /absolute/path.md`
- KIP, "By my mind: a file as a map": the last map again. The first time, this page.

## What becomes what

- **The title** is the first `#` heading, or the file name
- **Topics** are headings, and in Logseq the outermost bullets
- **What stands before the first topic** gathers on one small branch, the introduction, when there is more than one of it
- **A list, a paragraph, a code block** hangs on the heading above it
- **A line that ends with a colon** carries the list below it
- **A table** gives one node per row, named by its first cell
- **A task** has a ring: empty, with a dot, full, or crossed out. Logseq's `TODO`, `DOING`, `DONE`, `CANCELED` and Markdown's `- [ ]` and `- [x]` all count, on a list item that says something
- **A long text** is cut short until you stand on it, also the one under the title
- **A picture** is a small round one beside the text before it. Nothing is fetched from the web, and one that is missing says where it was looked for
- **A diagram**, a `bymysoul` code block, stays code with a round icon beside it. The icon opens it, drawn. What to write in it is in the [README of bymysoul](../bymysoul/README.md)
- **A book** (`type:: book` in Logseq) has its cover beside the title, and its properties as two quiet lines: whose it is, and how far you are. The cover is the page's own or the one Platen's shelf fetched
- **A link** to a Markdown file or a Logseq page opens as the next map

## Code, for example

```sql
SELECT id, title FROM notes WHERE status = 'active' LIMIT 10; -- only ten
INSERT INTO notes (title, status) VALUES ('Mind maps', 'active');
UPDATE notes SET status = 'done' WHERE id = 42;
DELETE FROM notes WHERE status = 'done' AND updated < '2026-01-01';
```

Name the language after the backticks and it gets quiet colours. Up to five lines are shown whole. A longer block shows four, and the rest when you stand on it.

## Steering <!-- map: star -->

An HTML comment at the end of a line. Other readers of the file do not show it.

- `<!-- map: open -->` starts unfolded
- `<!-- map: fold -->` starts folded; Logseq's `collapsed:: true` does the same
- `<!-- map: left -->` or `right`, for a topic: its side of the title
- `<!-- map: star -->` stands out a little
- `<!-- map: hide -->` is not on the map, and nothing below it
- `<!-- map: teal -->` is the colour of the branch, and of all that hangs on it until a line below names another one: `red`, `orange`, `yellow`, `green`, `teal`, `blue`, `purple` or `pink`, each as soft as the rest of the map. Without one a topic keeps the colour it gets from your accent <!-- map: teal -->
- `<!-- map: "with friends" -->` writes that on the branch: why it hangs there, and not only what. A long text is cut short until you stand on it, and `/` finds it too <!-- map: "like this" -->
- `<!-- map: ~> Keys "all of them" -->` is a dotted line to another heading, or any other line of the file, with words on it if you like. The start of its name is enough. Both ends have five small dots below them; the line itself shows only while you stand on one. When the other end is folded away, the line goes to the nearest branch you see and says what is in there. In zen it only starts, and fades; its words tell where it goes <!-- map: ~> Keys "like this" -->
- Several at once: `<!-- map: left star "with friends" -->`. A text after `~>` is for the dotted line, before it for the branch. After the name a comma: `<!-- map: ~> Keys, teal -->`
- Under a heading the comment can also stand on a line of its own
- A typo is told at the bottom of the page, with the hints that exist

## Keys <!-- map: left -->

- **Arrows** or `h` `j` `k` `l` walk; walking outward unfolds
- **Tab** goes to the next topic of the file, wherever you are; `Shift+Tab` back
- `t` is the table of contents: the same map with only its headings, all of them. Walk, and `Enter` or a click goes there, unfolded; `t` or `Esc` takes you back with your folds as they were. A file without headings shows its topics, and what carries something
- `:` shows a number on everything that is open, and goes along while you type one: `:2.1.3` is the third thing below the first below topic 2. A dot behind a number unfolds it, so you see how it goes on. `Enter` stays there, `Esc` takes you back with your folds as they were. A comma counts as a dot, and the introduction is 0
- `o` threads a numbered bead on the branch of every topic, or takes them off. It is remembered
- **Enter**, `Space` or a click unfolds, and folds again
- `a` everything open, or only the topics
- `g` goes to the other end of a dotted line, unfolded if it must be, and back. With more lines it takes them in turn
- `i` the picture of this node, big; `Enter` too when there is nothing to unfold. `←` `→` when there are more, `Esc` back
- `i` on a diagram opens it the same way: the arrows walk from element to element, `c` shows the code beside it, here and in bymysoul, `f` is the whole of it, `Esc` or a click beside it back
- `f` the whole map on the screen
- `z` zen: the node you are on fills the screen, with what is open below it, and the rest is a ghost. The arrows still walk; `z` or `Esc` leaves
- `/` searches while you type: every branch with a hit unfolds, and the hits light up
- **In a search** the arrows go from hit to hit, `Enter` stays there, `Esc` takes you back
- **After it** `n` and `N` go on, `Esc` takes the marks away. Accents and capitals do not matter
- `m` opens the node you are at in bymyheart, to read; `m` there comes back to what you read
- `Ctrl+O` opens the file with something else: KIP's list, Logseq first for its own pages
- `e` nvim; close it and the map is back, with your changes and your folds
- **Backspace** returns to the map you came from
- **Drag** moves, the wheel zooms
- `F1` all of this, on the page
- `Esc` closes

## How it behaves <!-- map: left -->

- It reads like a clock: down the right side, across, and up the left. A new map draws itself in that order. What hangs on a topic reads downwards on both sides
- You follow one thread: opening a branch folds its brothers. `a` turns that off
- A file of up to 25 nodes starts open; there is nothing to hide
- A topic keeps its side, so a map you know stays the map you know
- Nothing about a file is kept. The folds last until Qreep restarts

## Inside <!-- map: left -->

- `tools/bymymind/bymymind` reads the file with `pandoc` and prints the tree as JSON
- `ByMyMindLayout.qml` decides where things go
- `ByMyMindNode.qml` is one node and its branch
- `ByMyMindRim.qml` is the frame side that branches grow from
- `ByMyMindLink.qml` is a dotted line with its words; `ByMyMindLayout.route` finds its way
- `ByMyMindSearch.qml` finds words and marks them
- `tools/common/book.py` says what a book page is about, here and in bymyheart
- `tools/common/pictures.py` finds the pictures; `QyPicture` and `QyPictureView` in `components/` draw them, here and in bymyheart
- `tools/bymysoul/` reads a diagram; `QyDiagramView` in `components/` opens it
- `ByMyMindBody.qml` is the map, the keys and the eye that follows you

## Not here yet <!-- map: left -->

- Editing on the map
- A normal window, to have beside nvim
