# Platen

Fast notes on an old typewriter: one sheet of paper, one lamp, the desktop blurred away.
The typing line stays at the bottom of the screen and the sheet rolls to the cursor.

| IPC (`qreep-platen`) | Opens |
| --- | --- |
| `toggle` | an empty sheet |
| `last` | the note you touched last, saved or not |
| `journal` | today's calendar page, with what you already typed on it (`platen.journalTemplate`: `calendar` or `month`) |
| `book <title>` | finds a book, or opens the page you have; the title may be rough or empty |
| `books <query>` | the book shelf, in a window or page of its own |
| `booksPage` | the same, always as a full-screen page; `qreep-books.desktop` calls it |
| `project` | an empty sheet with the project templates beside it |
| `template <name>` | an empty sheet of that template |

The same call closes it again.

| Key | Does |
| --- | --- |
| `Ctrl+Enter` | files the note in the Logseq journal and closes |
| `Ctrl+/` | the command palette: type what you want, Enter does it |
| `F1` | shows every key |
| `Esc`, or the shortcut that opened it | saves like `Ctrl+Enter` when you changed something, then closes |
| `Shift+Esc` | closes; the text stays as a draft, only in Platen |
| `Ctrl+D` | the drafts: Enter opens one, `Ctrl+Enter` saves it to Logseq, `Delete` throws it away (into `~/Data/qreep/platen/discarded`), `Ctrl+Z` brings it back |
| `Ctrl+J` | goes to the journal page, and back to the note |
| `Ctrl+Shift+J` | puts the note's text on today's journal page, below what is there |
| `Alt+PageUp`, `Alt+PageDown` | older, newer note; says which are drafts |
| `Ctrl+Left/Right`, `Ctrl+Backspace/Delete` | move or delete by word |
| `Up/Down`, `Home/End`, `PageUp/PageDown`, `Ctrl+Home/End` | move over the page |
| `Shift` with any of those, `Ctrl+A` | select |
| `Ctrl+Z`, `Ctrl+Shift+Z`, `Ctrl+C/X/V` | as everywhere |

| Look | Keys |
| --- | --- |
| lamp, paper, cursor marks | `F2`, `F3`, `F4` |
| paper outside the light, darker or brighter | `F5`, `F6` |
| find a template, calendar language | `F7`, `F8` |
| sound: typewriter, wayvibes, off | `F9` |
| lit lines, fewer or more | `Ctrl+PageDown`, `Ctrl+PageUp` |
| cone width, cone length | `Alt+Left/Right`, `Alt+Down/Up` |

The keys, command palette, templates, drafts and book finder open at the foot of the screen, right of the page, or left of
it with `platen.browserSide`.

Papers (`platen.paper`): `aged`, `bloom`, and the dark `graphite`, `midnight` and `sepia`, which keep
their own brightness outside the light (`platen.darkBrightness`).

They save to `settings.json`, except the template, which belongs to the note. On the journal
page a calendar sets `platen.journalTemplate`; any other template opens a new note.

## Fill in what is missing

In `Ctrl+/` on a book's page. It looks the book up by the page's title and author, then fills the empty
`series`, `volume`, `published`, `isbn` and `tags`, and the empty sections for the premise, characters,
world and themes. Anything that has something in it stays as it is. The result is a draft: the message
names what was filled in, Esc saves it, and throwing the draft away (`Ctrl+D`, `Delete`) takes the
properties with it. Esc while it works stops it. A page without `author::` is refused, because the
title alone may find another book. Covers are not its job; the shelf fetches those.

`platen.bookAi` gets only the title, author, series and year, and the library's public description.

## A page that is only a draft

[Qookbook](../qookbook/README.md) leaves a recipe here before its page exists: a note with `new`, which has the properties, the photo and
what to check. `Ctrl+Enter` makes the page and puts the photo into the graph; when somebody made a page with that name
meanwhile, nothing is written and the draft stays. Thrown away like any draft, it was never in Logseq.

## Interview about a book

`Ctrl+T` on a book in the shelf, or "Interview me about this book" in `Ctrl+/` on its page. The machine
asks one question at a time (in red), Enter sends your answer, `Shift+Enter` is a new line. `Ctrl+Enter`
has the note written from your answers only, sorted into the sections of your book template. It opens as
a draft of the page: nothing is in Logseq before you save it, and no line that was there is changed.
Esc keeps the talk for another day. A finished one is set aside in `~/Data/qreep/platen/interviews`,
and `Ctrl+T` opens it again.

Your answers and that one page go to `platen.bookAi`; with `ollama` they stay on this machine.

## Sound

`platen.sound`: `typewriter` plays a keyboard pack of wayvibes from `~/.wayvibes/keyboard`
(`platen.soundPack`, the folder's name; only packs made of WAV files) at `platen.soundVolume`
percent, each key with its own file. Enter returns the carriage, and so does a line that runs
over the edge. `wayvibes` plays nothing of its own; `off` is silence. With `typewriter` and
`off` the bar's wayvibes service holds its keyboard at volume 0 while the paper has the keys.

## Book notes

`/book <rough title>` in KIP, `Super+Ctrl+B`, or the Book sheet in `F7`. Enter searches and then
takes the chosen book; `Tab` and `Shift+Tab` set the medium and the status, `Shift+Enter` makes
the page without AI, Esc stops. The new page opens in Platen and is saved back to
`pages/<Title>.md`; of its properties only empty ones are ever filled in, and only when you ask.

`tools/platen/book` does the work, in parts that do not know each other (`platen_books/`):

| Part | Does |
| --- | --- |
| `search.py` | search providers: Open Library, and Google Books with a `GOOGLE_BOOKS_KEY` |
| `metadata.py` | year, series, volume and genres from Wikidata; unknown stays empty |
| `covers.py` | the cover, into `assets/books/` |
| `writer.py` | the AI providers `claude`, `codex`, `vibe`, `ollama`, one prompt and one schema |
| `fill.py` | what an existing page is missing, and what goes there |
| `page.py` | the graph's own `book` template, duplicates, the new file |

The AI guesses what a misspelled title means and writes the premise, characters, world and
themes as they are at the start of the book. It gets only the title you typed and public book
facts, nothing from the notes. The other sections stay empty. The finder never writes to an
existing page; "Fill in what is missing" does that, as a draft.

Settings: `platen.bookAi`, `bookModel`, `bookStatus` (`in-progress`), `bookMedium` (`Kindle`).

## Book browser

`Super+Alt+B` or `/books [words]` in KIP open it without the typewriter: a window that stays while
you read pages in Platen, or a full-screen page. `Ctrl+Enter` swaps them (`platen.shelfMode`:
`window` or `page`). `Ctrl+B` in Platen shows it over the paper.

Every page with `type:: book`, as covers on shelves. Typing searches title, author, series, tags,
year and medium, and then your notes: words that are none of those must be in one line together. The
lines show beside the shelf, `Ctrl+Up/Down` chooses one and Platen opens the page there. `Tab` changes
which books, `Shift+Tab` their order (`platen.shelfOrder`) and `Ctrl+G` the groups: none, date,
series, author (`platen.shelfGroup`). `Ctrl+S` piles every group into a stack (`platen.shelfStacks`);
Enter opens a stack, Esc goes back. `Ctrl+F` marks a book as finished on the day chosen in a
calendar, and `Ctrl+R` starts a finished one again; they write the page's `status::`, `finished::` and `history::` and nothing else. A label under each book says audio, Kindle or paper.
Enter on a book asks what opens its page: Platen first, so Enter twice is the paper, then KIP's list
for a Markdown file (Logseq, nvim, Vivify, By my heart, By my mind). Those open the page at its top.
The full-screen page stays under By my heart and By my mind: close them and you are on the shelf
where you left it, also after `e` for nvim. When you go on to another program, the shelf goes too.
Over the paper, an unfinished note stays a draft. "Without my notes" are finished books whose
personal sections are empty.

A new part comes out, and you listen to the whole series again. `finished::` has room for one date, so `history::` keeps them
all: `history:: [[2026-03-02]] audio, [[2027-02-10]] Kindle`. `finished::` stays the last of them. A time you add later goes to its
place, and by hand a year or a month is enough (`2019`). A page without `history::` has the one time of its `finished::`. Grouped by date,
the book stands in every month it was finished in, and the statistics count every time.

A page's own `cover::` is used first. For the others `book covers` asks Open Library by title
and author, and keeps the pictures in `~/Data/qreep/platen/covers`; the pages are only read. A
cover nobody has is asked for again after 30 days.

## Templates

One JSON file each, in `templates/` or your own in `~/.config/qreep/platen/`.

| Key | Meaning |
| --- | --- |
| `title`, `search` | what `F7` finds it by, with the file name and the tags |
| `tags` | added to the first line of the note's block, `["#eos", "#[[two words]]"]`; never shown in the text |
| `header.type` | `calendar`, `month`, `project` or `book`; none is plain paper |
| `header.title`, `subtitle`, `emblem`, `color` | for `project`; emblem `sunrise`, `dots`, `clock`, `seal`, `balloon`, `tiles` or `none`, color `"#rrggbb"` |
| `header.height`, `header.margin`, `paperWidth` | sizes in pixels |
| `area.top`, `left`, `right` | where you type |
| `text` | what is on the page already |

## Where notes go

`tools/platen/platen` owns the files. Each note is a JSON file in `~/Data/qreep/platen/notes`,
kept while you type. `Ctrl+Enter` also writes one block into the journal of the note's date,
marked with a Logseq `id::`. Saving again replaces that block and nothing else. Edited in
Logseq meanwhile, the Logseq version is loaded; edited in both places, both stay in the journal.

A moved note's old block leaves the journal when the journal page is saved, unless it was
changed in Logseq. Its file is set aside in `~/Data/qreep/platen/moved`.

## Files

- `PlatenView.qml` draws the scene and holds the text. `PlatenPaper.frag` is paper, print and
  light, `PlatenInk.frag` the letters, `PlatenLight.glsl` the lamp both share, `PlatenGuide.frag` the metal. Each says how to compile it.
- `PlatenDesk.qml` keys, drafts, messages. `PlatenPanel.qml` the window. `Platen.qml` the IPC.
- `PlatenCommands.qml` is the list behind `Ctrl+/`; a new command goes there. `PlatenPalette.qml`
  draws it.
- `PlatenShelf.qml` is the book shelf. `PlatenBookshelf.qml` opens it on its own, in
  `PlatenShelfWindow.qml` or `PlatenShelfPage.qml`, in the colours of `PlatenShelfTheme.qml`.
  The page shows the dashboard's `BooksStats.qml` under the shelves when it is tall enough.
  `PlatenWords.js` is how the search reads text.
- `PlatenSounds.qml` finds the packs, `PlatenSpeaker.qml` plays one.
- `PlatenTemplates.qml` reads `templates/*.json` and yours from `~/.config/qreep/platen/`.
- `PlatenTheme.qml` every number; the `platen.*` ones can be set in `settings.json`.

`qs -p platen-preview.qml` from the Qreep folder runs it alone, saving into a scratch folder.
Tests: `python3 tools/platen/test_platen.py`.
