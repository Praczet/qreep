# kip

`kip` is the terminal side of KIP. It writes down what you just found, before
the next topic eats it. KIP owns the data; Mox will only display it.

| Command | Meaning | Tag |
| --- | --- | --- |
| `kip "text"` | Remember that this exists | `#kip` |
| `kip try "text"` | Try this later | `#kip/try` |
| `kip idea "text"` | Worth thinking about | `#kip/idea` |
| `kip todo "text"` | Something to do | `TODO`, no tag |
| `kip todo "text" --on monday` | Something to start on that day | `TODO` with `SCHEDULED` |

```bash
install -m 0755 tools/kip/kip ~/.local/bin/kip
```

## Adding

```bash
kip qsv: process and filter CSV from the terminal
kip try "qsv: process CSV" --example "qsv stats file.csv"
kip idea "Mox could read my shortcuts"
kip "qsv: process CSV" --dry-run   # show the block, save nothing
```

That goes into today's Logseq journal, through `lsq`:

```markdown
- qsv: process CSV #kip/try
  example:: qsv stats file.csv
```

Say what it is **and what it is for**. The purpose is what you will remember
later, so that is what search needs.

The tag is added for you. Quote notes containing shell characters like `|`, `*`
or `$`, because zsh gets to them first.

`kip todo` writes a plain Logseq task, so it behaves like any other `TODO` there,
including your queries. Mark it `DONE` in Logseq and it leaves the list. Only
`TODO` is listed, not `DOING` or `WAITING`.

`--on` takes `today`, `tomorrow`, a weekday (the next one), or `2027-01-04`, with a
time if you want one: `--on "monday 09:00"`. Lists show the day, and JSON todos carry
`scheduled` and `deadline` (`2027-01-04` or `2027-01-04T09:00`, empty without one), also
for dates set in Logseq itself. A todo is given in plain words: `[[brackets]]` and link
targets are taken out of the text, a day it is already scheduled for is not repeated, and
what it links to stands in `links` (`label`, `target`, and `path` when that file exists). Qreep's "Where was I?" keeps the task back until its day
and notifies you then; Logseq never does. A repeat such as `.+1w` is left to Logseq.

The first word matters: `kip idea for dinner` saves "for dinner" as an idea. For
plain text that starts with `add`, `try`, `idea`, `todo` or `list`, write
`kip add "idea for dinner"`.

`KIP_LOGSEQ_DIR` points at another graph, otherwise `lsq` uses its own config.
`KIP_LSQ` replaces the `lsq` executable. Without it, `kip` looks on `PATH`, then in
`~/go/bin` and `~/.local/bin`, because the launcher does not get your shell's `PATH`.

In the launcher, `/kip` does the same without a terminal. Everything after
`--example` is literal there, so quotes need no care:

```text
/kip try qsv: process CSV --example qsv sqlp a.csv "SELECT id FROM a" | qsv table
```

## Listing

```bash
kip list              # everything
kip list todo         # or note, try, idea, shortcut, tip; --kind todo is the same
kip list --json       # the kip-items-v1 document Mox reads; also `kip list todo --json`
```

Kip reads three places and never writes to any of them:

| Source | Kind | Where |
| --- | --- | --- |
| `logseq` | `note`, `try`, `idea`, `todo` | `#kip` lines and every open `TODO` in `journals/` and `pages/`, using `lsq`'s `:directory` |
| `hyprland` | `shortcut` | `hyprctl binds -j`, without mouse binds, switches and `XF86` media keys |
| `zsh` | `tip` | `~/.config/zsh/tips.txt`, one `keys\|description` per line, optional |

Each source reports its own `status` of `ok`, `missing` or `error`. One broken
source does not hide the others, and an error does not mean "nothing exists".
Each Logseq item's `source.url` is a `logseq://` link to its page, which is what
Mox's Open note button uses. A note's `id` comes from its text, so moving it keeps its id and rewording it
makes a new one.

## Not here yet

- Searching. Use `/notes` in KIP, but the Jarvis index does not refresh by
  itself, so run `jarvis -index-notes` to find anything new.

## Tests

```bash
python3 tools/kip/test_kip.py
```

They use temporary graphs and never touch your notes.
