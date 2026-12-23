# Platen

Fast notes on an old typewriter: one sheet of paper, one lamp, the desktop blurred away.
The typing line stays at the bottom of the screen and the sheet rolls to the cursor.

| IPC (`qreep-platen`) | Opens |
| --- | --- |
| `toggle` | an empty sheet |
| `last` | the note you touched last, saved or not |
| `journal` | today's calendar page, with what you already typed on it (`platen.journalTemplate`: `calendar` or `month`) |
| `template <name>` | an empty sheet of that template |

The same call closes it again.

| Key | Does |
| --- | --- |
| `Ctrl+Enter` | files the note in the Logseq journal and closes |
| `F1` | shows every key |
| `Esc` | closes; the text stays as a draft |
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
| next template, calendar language | `F7`, `F8` |
| lit lines, fewer or more | `Ctrl+PageDown`, `Ctrl+PageUp` |
| cone width, cone length | `Alt+Left/Right`, `Alt+Down/Up` |

They save to `settings.json`. `F7` belongs to the note; on the journal page it sets
`platen.journalTemplate`.

## Where notes go

`tools/platen/platen` owns the files. Each note is a JSON file in `~/Data/qreep/platen/notes`,
kept while you type. `Ctrl+Enter` also writes one block into the journal of the note's date,
marked with a Logseq `id::`. Saving again replaces that block and nothing else. Edited in
Logseq meanwhile, the Logseq version is loaded; edited in both places, both stay in the journal.

A moved note's old block leaves the journal when the journal page is saved, unless it was
changed in Logseq. Its file is set aside in `~/Data/qreep/platen/moved`.

## Files

- `PlatenView.qml` draws the scene and holds the text. `PlatenPaper.frag` is paper, print and
  light, `PlatenInk.frag` the letters, `PlatenGuide.frag` the metal. Each says how to compile it.
- `PlatenDesk.qml` keys, drafts, messages. `PlatenPanel.qml` the window. `Platen.qml` the IPC.
- `PlatenTemplates.qml` reads `templates/*.json` and yours from `~/.config/qreep/platen/`.
- `PlatenTheme.qml` every number; the `platen.*` ones can be set in `settings.json`.

`qs -p platen-preview.qml` from the Qreep folder runs it alone, saving into a scratch folder.
Tests: `python3 tools/platen/test_platen.py`.
