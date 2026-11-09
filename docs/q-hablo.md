# q-hablo

A small language-learning game. Mox offers a round, you accept or ignore it,
and for a few minutes the desktop tries to teach you something. It is not called
French because it should work for any language. French is just the first victim.

Status: design written 2026-11-09. Built so far: one task (look, cover, write)
in `modules/hablo/`, over hand-written cards in `fixtures/hablo/fr.json`, opened
by IPC. No Mox, no Vibe, no helper, no saved progress. The rest of this page is
still a plan, including the parts that sound confident.

## Starting Point

First learner, because the design leans on these facts:

- French, roughly A2. Reading is ahead of writing.
- Knows the words; spelling is the main problem (likely dyslexia).
- Building sentences: about 3 out of 5.
- Hearing a word helps with spelling it.
- Help language is English for now. Immersion is the goal.

## The Rule That Holds It Together

Mistral is a content generator, not a teacher.

| Job | Owner |
| --- | --- |
| Word list, frequency, English meaning | Wiktionary data (kaikki.org dumps, any language) |
| What to review and when | Plain code |
| Spelling checks and error types | Plain code |
| Words to suggest, sentences, stories, simple definitions, Mox's lines | Mistral through Vibe |
| Did your summary match the story? | Mistral, against key points written with the story |

Mistral may judge meaning. It may not judge whether French is correct. Those
sound similar and are not: the first is what language models are good at, the
second is where a weaker one is wrong with confidence.

## What You See

Mox offers one of two sessions, on a schedule or on demand. Clicking OK opens
the game.

### Quick tasks

Three minutes of mixed tasks, chosen by the game. The time is the session
length only: no clock per task, and it ends after the task you are on. Time
pressure makes spelling worse and proves nothing.

| Task | Tests | Note |
| --- | --- | --- |
| Look, cover, write | Spelling | See the word, it vanishes, type it, compare. The main task. |
| Fill the gap | Spelling in context | The gap is cut by code, so the answer is known. |
| Hangman | Spelling | Letters must be given left to right, otherwise it is just guessing vowels. |
| Word order | Sentence building | The original sentence is the answer. No grading needed. |
| Dictée | Sound to spelling | Hear it, type it. Never tried yet, so unproven. |
| Flashcard | Recognition | New words only. Easy to feel good on while learning little. |

All of these are views of the same material: one word plus one sentence.
Mistral makes material, not games.

Spelling tasks say the word aloud.

### A story

```text
read -> write what you understood -> cards while Mox reads -> "Mox has finished" -> results
```

1. A short text at your level plus about a quarter of the next one.
2. You can click any word to peek at its translation. Clicks are recorded.
3. You write what you understood, in English, typos welcome. Spelling is not
   tested here at all.
4. Scoring runs in the background. Meanwhile you get cards: words you peeked at
   first, then the story's new words, then normal due cards.
5. A quiet banner inside the game says the result is ready. Finish your card or
   press a key to go now. Either way the card is not lost.
6. Results say which key points you caught and missed, and show the part of the
   text that held each answer.

Later, the same session from audio: same story, same key points, only the
delivery changes. Replay and slower speed. Recording your own voice is long,
long, long in the future.

### When scoring goes wrong

- **You quit while waiting:** the result arrives anyway. Next time Mox opens with
  "your story came back".
- **The model fails or returns garbage:** the summary is already saved. It is
  retried in the nightly batch and you see the result tomorrow.

## Immersion

Every piece of text exists twice: the language you are learning, and English.
Words, definitions, sentences, Mox's comments, buttons.

- **Interface language is a setting.** Switch it and it stays. A2 can handle an
  all-French screen from day one.
- **Content is a peek.** Hold a key to see English, release it and it is gone. A
  toggle would stay on, and then you are learning in English with extra steps.
- **A peek is information.** A card answered after peeking comes back sooner.

### Definitions

Real dictionary definitions are written for natives, and often use harder words
than the word itself.

| Text | Source |
| --- | --- |
| English translation | Wiktionary |
| Simple definition in the learned language | Mistral, easy words only |
| Check | Code measures how many words in the definition are common or known |

Code can check that a definition is simple, not that it is right. The English
behind the peek key is how nonsense gets caught, and a "bad card" key throws it
away.

## Spelling

Knowing a word and spelling it are scored separately. Otherwise the game keeps
announcing that you do not know words you know.

Code sorts each error: accent only, silent letter missing, letters swapped,
wrong word. Feedback shows exactly which letters went wrong, not a red "wrong".

The nightly batch gets the error patterns and writes tomorrow's material around
them. Code finds the pattern; Mistral only has to write sentences.

Accents need an easy way to type them. A missing accent caused by the keyboard
does not count as an error.

Text size and letter spacing are settings.

> **Mox's manners**
>
> Mox may be rude about peeking. Mox never comments on spelling. A game that
> mocks the exact thing you find hard gets uninstalled.

## Level

"A2 + 0.25" is too vague to ask a model for, because it drifts. Code pins it down:

- nearly all words known, with a few new ones (about 95% known is the target),
  measured against your list;
- a limit on sentence length;
- a short list of allowed grammar in the prompt, plus one structure from the
  next level.

Scores move the level, per language. It starts from a setting.

The useful word range at A2 starts around the 1000 most common words and runs to
maybe 3000. Frequency is only a guess at what you know, so a "too easy" key
removes a word for good, and the first sessions double as a placement test.

## Where Things Live

| Part | Place | Job |
| --- | --- | --- |
| Surface | Small top-level module in Qreep | Shows tasks, IPC, Mox's way in |
| Game logic | Helper in `tools/`, like `triagectl` | Today's tasks, review timing, scoring, inbox check |
| LLM data | `/home/adam/Data/qreep/q-hablo/data-llm` | Everything Vibe reads and writes. Nothing here is trusted |
| Game data | `/home/adam/Data/qreep/q-hablo/data` | SQLite, accepted material, audio. Helper only |

QML asks "next task?" and displays the answer. If this ever leaves Hyprland, the
helper and the data move and only the QML is lost.

Proposed names, not settled: `modules/hablo/`, IPC target `qreep-hablo`, helper
command `q-hablo`.

### Two folders

```text
q-hablo/
├── .git
├── data/            helper only: SQLite, accepted material, audio
└── data-llm/        Vibe's whole world
    ├── .vibe/       Vibe's project config
    ├── context/     helper writes: tasks and your error patterns
    ├── inbox/       Vibe writes: new material
    └── scoring/     story summaries going in, results coming out
```

Vibe gets `data-llm/` and nothing else: not the Qreep code, not `data/`, not the
repository's `.git`. A confused model cannot damage progress it cannot reach.

**Only the helper crosses between the two folders.**

- Accepted material is copied into `data/`, so Vibe cannot rewrite a card after
  it has passed the check.
- Vibe never reads the database. The helper exports what Vibe needs into
  `context/` and overwrites it on the next export, so damage there costs nothing.
- Git tracks `data-llm/`, which gives a history of what Mistral wrote and an easy
  undo for a bad batch. `data/` is ignored, because SQLite diffs terribly. It
  needs its own backup or a text dump.

### The folder is the contract

Vibe writes files, the helper reads them, and neither knows how the other works.

```text
Vibe -> data-llm/inbox -> dumb check -> data/ -> game
```

The check rejects anything malformed, and any sentence that does not contain its
target word. Weak models fail that more often than you would hope.

Each language is one folder under `data/`: words, alphabet, accent rules,
interface strings, material. Accent rules decide things like whether `e` reveals `é` in hangman.

### Batch and live

| Mode | When | What |
| --- | --- | --- |
| Batch | Nightly, through `modules/schedule/` | Words, sentences, stories with key points, definitions, Mox's lines, audio |
| Live | After a story summary | Scoring only |

Mox's comments are prepared overnight from your results, so "you missed
*emprunter* again" feels live and arrives instantly. They are in the learned
language with English behind the peek, so they count as practice too.

Scoring runs in the background and lands as a result file in
`data-llm/scoring/`, which the helper checks before the game believes it. Waiting is part of
the game, so it does not matter whether it takes 5 seconds or 2 minutes.

## Unknowns

- Does Vibe run unattended, and can it really not write outside `data-llm/`?
  Test this first. It is the only unknown that could change the plan. Ask it to
  write to `../data/`: a limit on file tools may not cover shell commands. If it
  gets through, turn off its shell tool or run it in `bwrap` with `data-llm/` as
  the only writable path.
- `data-llm/.vibe/` sits inside the folder Vibe may write to. If its permissions
  live there, it may be able to edit its own permissions. Check, and keep that
  path read-only if so.
- If Vibe is awkward for one live scoring call, that call can go straight to the
  model and Vibe keeps the batch work.
- Local text-to-speech (Piper is the candidate). Listen to the French first:
  linking between words is where these usually slip.
- How often Mox asks.
- Whether a Mistral story's key points are good enough to score against.

## Related

`docs/mot-du-jour.md` is the existing word-of-the-day card on the dashboard. It
is a separate pipeline and q-hablo does not replace it, but it is the same shape:
something outside the shell prepares JSON, and Qreep reads it without developing
opinions about lexicography.
