# bymyheart

Learning a text by heart: a speech, a poem, a long joke. The text fades as you know it,
and a lector reads it with you, because knowing a word and saying it are two problems.

Open it from KIP ("By my heart"), or:

```bash
quickshell -c qreep ipc call qreep-bymyheart toggle
quickshell -c qreep ipc call qreep-bymyheart learn the-final-speech
```

`learn` opens one text straight away, by its file name without `.json`.

## How it works

You learn one **passage** at a time (a paragraph, a stanza), in small **steps**: the
lines of a poem, the sentences of prose.

The text is wrapped around a drum. The passage you learn is in front; the one before
rolls away over the top and stays readable, because the join is where people get stuck.
The next one waits below and fades with the stage, so it gives nothing away. The mouse
wheel anywhere on the page, a click on a neighbour, the wave and the arrow keys all turn the drum.

| Stage | What is left |
| --- | --- |
| Read | everything |
| Thin letters | about half the words, and the first letter of the others |
| Thin | the same half, without the letters; the same stage again takes other words |
| Letters | first letters |
| First words | the start of every step |
| Nothing | you |

Words keep their place at every stage. Recite a step, press Enter, compare, go on. A
word you peeked at stays in another colour until you leave the passage.

| Key | Does |
| --- | --- |
| `1`–`6` | stage |
| `↑` `↓`, or `←` `→` | passage |
| `Enter` | said it: show this step, go to the next |
| `Backspace` | one step back |
| `p`, or click a gap | peek at a word |
| `Space` | listen, or stop |
| `e` | echo: he reads a step, then waits for you to say it |
| `t` | together: a count-in, then you speak along |
| `l`, or click the plant | you know it by heart, or not after all |
| `F1` | the keys of the page you are on |
| `Esc` | closes the innermost thing, the page last |

Click a visible word to hear it alone and see how it is pronounced.

## Reading a Markdown file

```bash
bymyheart README.md     # scripts/bymyheart_v0.0.1, copied to ~/.local/bin by scripts/install
quickshell -c qreep ipc call qreep-bymyheart read /absolute/path/README.md
```

The same drum, only to read: no stages, no plant, nothing to learn. `pandoc` reads the
file and `markdown.py` cuts it into passages of about a dozen rows. Code stays as it is, line by
line, on a pane, and in one piece unless it is very long; code that names its language gets quiet
colours (`tools/common/codecolour.py`, shared with bymymind). A table lies on a pane too, with real
columns; what is too wide wraps inside its cell. The wave has a dot for each section, not each passage. A clicked
word shows its pronunciation and meaning, without sound. `Space` makes the audio of the
passage in front and plays it; nothing is made before you ask. That audio lives in
`$XDG_RUNTIME_DIR` until you log out, and nothing about the file is kept. `m`, or the brain at the top,
opens bymymind at what you were reading: the sentence being read aloud, the one of the open
word card, or the passage in front. `m` there comes back, with the node you were at marked.
A picture stands left of the text it follows, small and round, and smaller still while the drum
turns. Click it, or choose it with `i` and press `Enter`: it opens whole, and `←` `→` go on when
that text has more of them.
A `bymysoul` code block has a round icon there, and that one opens the diagram on the whole screen: the
arrows walk in it, `c` shows its code, `Esc` comes back ([bymysoul](../bymysoul/README.md)).
`t` is the table of contents: the wave below the text stands up and becomes a rail line with the headings
as its stations. It swings out for the deeper ones and is solid up to where you are. The arrows go from station to station, `←` `→` only to the
main ones, `Enter` or a click gets off there, `t` or `Esc` goes back. In a text you learn `t` is still
*Together*.
A task has the ring of bymymind in front of it, and what is done goes quiet: `TODO`, `DOING`, `DONE`, `CANCELED`, `- [ ]` and
`- [x]` (`tools/common/logseq.py`, shared with bymymind).
A page from the journal folder is a day: its number stands beside the weekday, with the month, the week and how long ago it
was below, and its top bullets are paragraphs. The folder is `bymyheart.journal` in `settings.json`; without it,
`~/Notes/Logseq/journals`.
A recipe (`type:: recipe`, see [Qookbook](../qookbook/README.md)) has its photo beside the title, and its times, portions and taste below it.
A book (`type:: book` in Logseq) has its cover beside the title, and whose it is and how far you are
in the place of the path; `i` gets to the cover after the pictures of the passage. The lector reads
none of it (`tools/common/book.py`, shared with bymymind).
`Ctrl+O` opens the file with something else: KIP's list of Markdown openers. `Esc` closes.

## The plant

The only progress there is, in the list and in the corner of the page: a seed for a text
you never opened, a sprout with one leaf after the first time, two leaves after the
second, and a closed tulip when you mark it learned. No scores, no streaks, and
nothing wilts.

## What a word means

The card also says what the word means, offline: `tools/bymyheart/meaning.py` asks sdcv
(WordNet, then Wiktionary; the same dictionaries as KIP's `/def`). A word has many
meanings, so the local Ollama (`qwen3:4b-instruct`) reads the sentence and picks one. It
only picks a number, it never writes a definition. Until it answers (3 to 8 seconds, the
first time up to 20) the dictionary's own guess stands there faintly. The choice is kept
in `meanings/`, so the next click is instant. Without Ollama the guess stays; without
sdcv, for small words such as "the", and in a French text there is no meaning.

## The title

Its words can be clicked like any other. The lector says it before the first passage, in
every mode; the title is in colour meanwhile. A Markdown file keeps its title to itself.
Audio made before there were spoken titles lacks it: run `speak` once more.

## The glass card

The word card and the voice box lie on the text like a pane of glass. Hyprland blurs what is
behind the page, not the page's own words, so `components/QyGlass.qml` draws a blurred copy of
them and `ByMyHeartBody.qml` cuts the sharp ones out underneath. Both only while the card
is open. Without a GPU (`QT_QPA_PLATFORM=offscreen` alone) neither is drawn, nor the text.

## The lector

Pocket TTS, on this machine. The accent belongs to the voice, so choosing British or
American changes both the voices and the pronunciation shown (`espeak-ng`). "Create
audio" makes one file per step and then one per word; the text can be used meanwhile. It
goes on when you close the page. A long speech takes a few minutes, once per voice.

He reads, he does not perform. For Chaplin's anger, watch Chaplin.

## Files

Texts are often somebody's copyright, so they stay out of this repository:

```text
~/Data/qreep/bymyheart/
├── texts/<name>.json            one text
├── meanings/<name>.json         which meaning each clicked word has; safe to delete
├── progress.json                times opened, and the day you learned it
└── audio/<model>/<voice>/       one .ogg per step or word, named by the MD5 of the words
```

In a text file, `passages` is a list of strings; a line break inside one makes it verse.
`say` fixes a word the lector gets wrong: `{"Hynkel": "Hinkle"}`, then `speak` it again. The
fix also changes the pronunciation on the word card, and capitals do not matter.

`tools/bymyheart/bymyheart` does the file work, and is useful alone:

```bash
tools/bymyheart/bymyheart import-logseq "Page name" --title "Title" --author "Author"
tools/bymyheart/bymyheart speak the-final-speech
```

## Not here yet

- Recording yourself and comparing.
- The lector whispering the next line when you are stuck.
