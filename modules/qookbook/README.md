# Qookbook

Your recipes: Logseq pages with `type:: recipe`, on shelves, the chosen one beside them, the week you cook them in below, and what to buy for it.

```bash
qookbook                                                  # the page
qookbook https://aniagotuje.pl/przepis/gulasz-wolowy     # a new recipe, scripts/qookbook_v0.0.1
qookbook ~/Downloads/soup.pdf
wl-paste | qookbook -                                     # the text you copied
quickshell -c qreep ipc call qreep-qookbook toggle       # search "onion garlic", add "https://…"
```

In KIP: `/recipes [words]`, `/recipe <link, PDF or text>`.

## The page

Type a dish, or what is in the fridge: every word has to be in the recipe, in its name, ingredients, taste, kind or tags.

| Key | |
| --- | --- |
| arrows | another recipe |
| `Enter` | the recipe over the whole page, with the cooking as a diagram; `Esc` goes back |
| `+`, `-` | for one person more or fewer. A recipe that does not say for how many takes ½, 1½, 2… times |
| `Tab`, `Shift+Tab` | breakfast, lunch, dinner, up to 30 minutes, not cooked yet; the order |
| `Ctrl+D`, `Ctrl+W` | puts the recipe on a day; walks through the week |
| `Ctrl+O` | opens the page with Platen, Logseq, nvim, By my heart, By my mind |
| `Ctrl+V`, `Enter` | makes a draft of a new recipe from what you copied |
| `Ctrl+S`, or `:w` | saves a draft: now it is a page in Logseq, and it can be planned |
| `:`, or `Ctrl+/` | all commands, as in vim: `:plan`, `:week`, `:e`, `:q` |
| `Ctrl+L` | the shopping list for the week on show |
| `Ctrl+T` | asks you for a recipe that is written down nowhere |
| hold `Ctrl` or `Alt` | every place shows the key that leads to it, as in Places |
| `Ctrl+1` to `Ctrl+9` | a recipe on the shelf |
| `Ctrl+F`, `Ctrl+W`, `Ctrl+R` | the search, the week, the recipe over the whole page |
| `Alt+1` to `Alt+7`, `Alt+B`, `Alt+L`, `Alt+D` | a day of the week; its breakfast, lunch or dinner |

In the large view the arrows walk from box to box, and the step stands below in full. Which step belongs to a box is found by its words
(`belongs` in `recipe_shelf.py`); a box without one, such as Serve, says nothing.

`+` and `-` change only the ingredients. The steps go on saying what the page says ("2 tbsp of the flour"), and the page tells you so.
Close to an amount, "about 270 g" goes away as well, because it was about the other amount.

What the importer made and nobody has saved yet stands there too, as DRAFT, and the card says what to check in it.

## The week

`Ctrl+D` takes the recipe into the week, to the first free day for a meal it is good for. The arrows move it, past the end is the next
week, `Enter` cooks it then, and `L` only eats what is left of it. `+` and `-` still count, and the plan remembers for how many.
A click on a day does it too, and so does the mouse: drag a recipe from the shelf onto a day.

Or the other way round. `Ctrl+W` goes to the week with empty hands, two lines lead to the day and the meal you are at, and `A` asks what to
put there: the shelf has the keys then, type or walk to a recipe, and `Enter` puts it on that spot. Goulash and beetroot can be one meal;
they stand side by side. The card shows what stands where you are:

| Key | |
| --- | --- |
| `Enter` | that recipe over the whole page; where nothing stands, it asks as `A` does |
| `A` | another dish for this meal. `Shift+Enter` on the shelf only eats what is left of it |
| `M` | moves the meal: arrows, then `Enter`. Or drag it. Its amount, its stars and what you wrote go along |
| `Tab` | the next dish, when there are more for that meal |
| `Space` | it is cooked; again, and it is not |
| `1` to `5` | how good it was, which means it is cooked |
| `N` | what to remember about it |
| `Delete` | takes it out. Not what is cooked, and not where you wrote something |
| `Ctrl+D` | the same recipe on another day |
| `Ctrl+←`, `Ctrl+→` | another week; this works outside the week as well, and while you drag |

After `Space`, `1` to `5` and `N` a line asks how it was. Type what to do better the next time (`↑` and `↓` are the stars), `Enter` keeps it.
`Esc` says nothing, and it is cooked all the same.

All of it is on one Logseq page, `Meals`, as tasks:

```
- TODO Cook [[Beef goulash]] for dinner, 2×
  SCHEDULED: <2027-01-04 Mon>
- DONE Eat [[Beef goulash]] for lunch ★★★★ less salt
  SCHEDULED: <2027-01-05 Tue>
```

Logseq shows a scheduled task in the journal of its day, and you can tick it off there. What stands behind it is how it was, and
the card says so the next time: "★★★★ · cooked twice, last on 12 December · less salt". Anything else on that page stays as it is.
A draft cannot be planned, because there is no page to link to.

Two settings in `settings.json`, and only for this week. Every other calendar here starts on Monday.

| | |
| --- | --- |
| `qookbook.weekStart` | the first day, `monday` without it |
| `qookbook.myWeek` | `2027-01-02`: any day of a week in which you cook. Every second week from there is yours, and the page opens on the next one. Without it, all are |

## The shopping list

`Ctrl+L` adds up what the meals of that week need, in the order of a shop, and says which dish it is for. Nothing is bought for what is
only eaten up, for what is cooked already, or for a day that is over.

| Key | |
| --- | --- |
| `↑`, `↓` | another thing |
| `Space` | you have it. The first time this saves the list |
| `H` | it is always at home, or not any more |
| `A` | something no recipe needs, such as coffee; `Delete` takes it off again |
| `←`, `→` | for fewer or more days, when you shop twice a week |
| `Ctrl+S` | saves it in Logseq, `Ctrl+O` opens that page |
| `Ctrl+C` | copies what is still to buy |
| `Ctrl+P` | prints it, after you said on which printer. It remembers that one |

The phone reads the code beside it and has the list as text. A list with more than 1400 letters has no code.

What is always at home stands below, with how much the recipes need. `Space` there puts it on the list this once.

Two onions in one recipe and 350 g in another are 800 g when a page says what an onion weighs, and `2 + 350 g` when none does. Spoons of
flour, sugar, butter and salt become grams beside grams. Half a lemon is one lemon. A `?` stays a `?`. Water is not bought.

It lies on the Logseq page `Shopping`, so you can tick it off there too:

```
- At home: salt, pepper, olive oil
- Shopping for 2 to 8 January 2027
  from:: 2027-01-02
	- Vegetables and fruit
		- TODO 1 kg beetroot
		- DONE 2 onions
	- Also
		- TODO coffee
```

When the plan changes, the page says so and `Ctrl+S` writes the list again. A tick stays as long as it is enough: two onions ticked off
are enough for one, and for three it says "you ticked off 2 onions". What is under `Also` is yours and stays. What you write anywhere
else inside that list does not. `At home` is a line you can change; without it there is a usual one (`HOME` in `shopping.py`).

## A new recipe

Nobody here will ever type one in. So you paste it: a link, the path of a PDF, or all of the text, from a mail or a chat.
It sees which one it is (`kind_of` in `recipe_source.py`; text is anything with 20 words or more). A minute later you have a page with the
ingredients, the steps in plain English, and a drawing of the whole cooking.

Go on with what you were doing: a notification says when it is ready, and "Show it" shows it here. If you only waited, Qookbook goes
there by itself. `Ctrl+S` makes the page. To change something first, `Ctrl+O` opens the draft in Platen, where `Ctrl+Enter` saves it.
Before that, nothing is in Logseq, not even the photo, and the draft waits on the shelf and in Platen's list of drafts.

## A recipe from memory

Grandmother never wrote it down, and she was right: nobody could have read it. `Ctrl+T` asks you for it, one question at a time. Say all
you remember in the first answer, in any order and any language. What it has of the recipe so far stands beside it. Looked for a dish
you do not have? `Ctrl+T` starts with that name.

| Key | |
| --- | --- |
| `Enter` | your answer. With nothing in it: you do not know, and it does not ask again |
| `Shift+Enter` | a new line |
| `↑` on an empty line | back to the answer before, to change it |
| `Ctrl+Enter` | writes the recipe down, as a draft like any other. It says when it has enough, but you may stop earlier |
| `Ctrl+N` | another recipe; this one waits until that one is done |
| `Esc`, `Ctrl+T` | later. `Ctrl+T` goes on where you were, also tomorrow |
| `:forget` in `Ctrl+/` | throws it away |

It never proposes an amount, a time or an ingredient, because you would say yes to it. What you do not know is a `?` in the draft, and the
draft says what is open: what has no amount, what you named and is not there, and what no step does anything with.

Every talk is a file in `~/Data/qreep/platen/recipes`, and stays there when it is over or thrown away.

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

The AI gets the text of that page, or your answers, and the tags of your recipe pages, nothing else from your notes, and it has no tools.
With `ollama` nothing leaves this machine, but a small model makes a worse cook.

Settings in `settings.json`: `qookbook.ai` (`claude`, `codex`, `vibe`, `ollama`) and `qookbook.model`.

## What it cannot do

- A scan, or a photo of a book: there is no text in it
- A site that lets no programs in: save the page as a PDF in the browser and give it that. A PDF brings no photo along
- Say what things cost, or find every shelf: what it does not know is under `Other things` (`AISLES` in `QookbookShopping.js`)
- The same link twice: it opens what you have. Text has no link, so pasting it twice makes a second draft

## Files

- `Qookbook.qml` opens the page, takes the links and what you told, one at a time, and sends the notification
- `QookbookPage.qml` is the window, `QookbookBody.qml` everything in it, `QookbookSheet.qml` the large recipe. The last two have no Quickshell: `tests/tst_qookbook.qml`
- `QookbookAmounts.js` counts the amounts, `QookbookMeals.js` the days
- `QookbookCommands.qml` are the commands; the pane they stand in is Platen's `PlatenPalette.qml`
- `QookbookWeek.qml` draws the week; `QookbookBody.qml` has its keys
- `QookbookShopping.js` adds up and sorts the list, `QookbookList.qml` draws it; `shopping.py` keeps the page `Shopping`, `shopping_paper.py` makes the sheet (Pango and Cairo) and the code (`qrencode`)
- `QookbookInterview.qml` is the talk you are in, and lives on when the page closes; `QookbookTalk.qml` draws it; `recipe_talk.py` asks the questions
- `QookbookDrag.qml` tells a click from a drag, `QookbookPlate.qml` is a dish as a round photo; the key caps are `PlacesKeyCap.qml` from Places
- `tools/qookbook/qookbook` does the work: `recipe_source.py` reads the page, `recipe_ai.py` asks and compares, `recipe_page.py` writes, `recipe_shelf.py` reads, `meals.py` keeps the page `Meals`
- Platen keeps the draft: a note with `new` is a page that does not exist yet ([platen](../platen/README.md))
- `tools/qookbook/test_qookbook.py` has made-up pages, no web and no AI
