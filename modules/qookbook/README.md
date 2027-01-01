# Qookbook

Recipes as Logseq pages. So far it takes them in; the page and the shelf to look at them come next.

Nobody here will ever type a recipe in. So you give it a link, and a minute later you have a page with the
ingredients, the steps in plain English, and a drawing of the whole cooking.

```bash
qookbook https://aniagotuje.pl/przepis/gulasz-wolowy     # scripts/qookbook_v0.0.1
qookbook ~/Downloads/soup.pdf
quickshell -c qreep ipc call qreep-qookbook add "https://…"
```

Or `/recipe <link or PDF>` in KIP. Go on with what you were doing: a notification says when it is ready, and
"Open the draft" shows it in Platen. `Ctrl+Enter` there makes the page; `Esc` keeps the draft, and it stays in Platen's
list of drafts. Before that, nothing is in Logseq, not even the photo.

## A recipe page

`pages/<Title>.md` with `type:: recipe`. What you see first is at the top; what is only for searching is under the last heading.

| At the top | |
| --- | --- |
| `title`, `alias` | the English name, and the one on the page when that is another language |
| `mealtime` | `breakfast`, `lunch`, `dinner`: none, some or all. None is for a sauce or a bread |
| `serves`, `makes` | `4`, or `about 1.7 l` when the page does not count in people |
| `time`, `hands-on` | the whole time, and how much of it you have to stand there |
| `source`, `author`, `cover` | where it is from; the photo lies in `assets/recipes/` |

Then `Ingredients` (the amount first), `Steps`, `Diagram` (a [bymysoul](../bymysoul/README.md) block), `Good to know`, `My notes`,
and `About` with `taste`, `kind`, `main`, `cuisine`, `effort`, `equipment`, `season`, `keeps`, `diet`, `kcal` and `tags`.
The words for `taste`, `kind`, `effort` and `season` are a fixed list in `tools/qookbook/recipe_ai.py`, so that a search finds all of
them. What the page does not say stays empty.

By my heart and By my mind show the photo and the best of it beside the title (`tools/common/recipe.py`) and leave `About` out.

## Who knows what

Most recipe sites describe their recipe for search engines, as data. Times, author and photo are copied from there, and it is
what the AI has to agree with. The AI translates, converts cups and °F, puts the steps in order, draws, and picks the words to search by.

Then the tool compares, and what does not fit is told in the notification and each time you open the draft:

- an ingredient of the page that is not in the list
- an ingredient without an amount: it is a `?`, never a guess
- a number that is not on the page: converted, or wrong

The AI gets the text of that page and the tags of your recipe pages, nothing else from your notes, and it has no tools.
With `ollama` nothing leaves this machine, but a small model makes a worse cook.

Settings in `settings.json`: `qookbook.ai` (`claude`, `codex`, `vibe`, `ollama`) and `qookbook.model`.

## What it cannot do

- A scan, or a photo of a book: there is no text in it
- A site that lets no programs in: save the page as a PDF in the browser and give it that. A PDF brings no photo along
- The same link twice: it opens what you have

## Files

- `Qookbook.qml` takes the links, one at a time, and sends the notification
- `tools/qookbook/qookbook` does the work: `recipe_source.py` reads the page, `recipe_ai.py` asks and compares, `recipe_page.py` writes
- Platen keeps the draft: a note with `new` is a page that does not exist yet ([platen](../platen/README.md))
- `tools/qookbook/test_qookbook.py` has made-up pages, no web and no AI
