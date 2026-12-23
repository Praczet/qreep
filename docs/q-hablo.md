# q-hablo

A small language-learning game. Mox offers a round, you accept or ignore it,
and for a few minutes the desktop tries to teach you something. It is not called
French because it should work for any language. French is just the first victim.

Status: design written 2026-11-09. Built so far: hangman, puzzle, look-cover-write,
definitions, flashcards, the ladder and the Carnet (every word, its rungs, score,
review date, trouble spots and last attempts, all read from the log) in `modules/hablo/`,
in one normal Hyprland window with a menu on the left (Ctrl+1-8), over hand-written cards in
`fixtures/hablo/fr.json`, opened by
IPC. Each answer is logged to `data/hablo.db` through the `sqlite3` CLI, and Mox
comments through Fovara. No Mox offer yet, no Vibe, no helper, no charts. The rest
of this page is still a plan, including the parts that sound confident.

`Ctrl+Enter` swaps the window for a full-screen page and back, and Qreep remembers
which (`hablo.mode` in `settings.json`). The round survives the swap: `HabloBody.qml`
is the game, `HabloWindow.qml` and `HabloPage.qml` only hold it. While you write
about a story, `Ctrl+Enter` sends the text instead.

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
| Word list, frequency, English meaning, pronunciation (IPA) | Wiktionary data (kaikki.org dumps, any language) |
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
| Hangman | Spelling | The rude original: a guess reveals every copy, each miss adds a gallows piece. Four levels, below. |
| Puzzle | Spelling | The word in pieces plus sound-alike fakes. Levels below. |
| Word order | Sentence building | The original sentence is the answer. No grading needed. |
| Dictée | Sound to spelling | Hear it, type it. Never tried yet, so unproven. |
| Definition | Meaning | One word, three definitions. Levels below. |
| Flashcard | Recognition | Revision, and the filler while a story is scored. Easy to feel good on while learning little. |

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
> Mox has none. After three misses in a word Mox starts commenting, in the real
> bubble through Fovara's `say` IPC, or in the panel if Fovara is not answering. Losing
> ends with the avatar hanged. It has to be fun, in the old-school way: mistakes
> end in a punishment for the little figure, not a gentle pop-up about growth.

### Hangman levels

| Level | Letter marks | Used letters on the keyboard | Asking again for a wrong letter |
| --- | --- | --- | --- |
| Easy | Handwriting lines: 2 for `a`, 3 with one above for `t`, 3 with one below for `g` | Disabled | Free |
| Normal | One line | Disabled | Free |
| Hard | One line | Not marked | Free |
| Super hard | One line | Not marked | Costs a life |

Every level reveals all copies of a guessed letter. A base letter and its accents
count as one guess, so `e` also reveals `ê`, shown in yellow. Later, a word played
with few errors can move up a level by itself.

### Scenes

The punishment is a scene: one file in `modules/hablo/scenes/` that only hears
"miss 3 of 10" and how the round ended. Its remarks and last words live in the
language pack. Scenes draw on a small fixed stage, and `sceneScale` in the theme
sets how large it is shown. Built: `ufo` (one cow per life), `gallows`, `station` (one ray
lit per miss, all of them fire on the last), and `door` (one red light per wrong
code while an egg cracks behind the astronaut; the last one hatches it), and `shark`
(a nod to an old C64 torture screen: each miss is a snowball shoved into the pool,
the water rises under your swinging friend, and the last one brings the shark up;
no clock, unlike the original). Each word
gets a random one, never the same twice running; `setScene` can pin one. Ideas
waiting their turn: Mox destroying cards, guillotine, *la grève*,
Cyrano's duel, Don Quixote, the Wawel Dragon, Icarus, Sisyphus, Pompeii.

Other time-outs to try beyond the scene ending: a rescue (type the word from
memory to undo the disaster), Mox locking the keyboard, Mox taking back a letter,
Mox tearing up a learned word so it returns for review.

### Puzzle

Drag, click or press a number to put pieces in the slots; Enter checks the whole
word. Correct pieces lock, the rest go back to the tray, and each wrong check
costs one of 5 lives and moves the same scenes as hangman. Dropping a piece is
free on purpose: instant feedback would make it trial and error.

| Level | Pieces | Fakes |
| --- | --- | --- |
| Easy | 2-3, cut at syllables | 1 |
| Normal | 3-5, usually one more than the syllables | 2 |
| Hard | two letters each (odd words end in a single letter) | 3 |

The fakes are the point. Without them this is an anagram. They come from the
language pack's `puzzle.swaps`, groups of spellings that sound alike (`em`/`en`,
`au`/`eau`/`o`), so *emprunter* can offer `en` next to `em`. Syllable cutting is
a small heuristic over `puzzle.vowels` and `puzzle.onsets`: it cuts where a reader
would, most of the time, and nobody should quote it. The check compares the finished
word, so two identical pieces are interchangeable.

### Definition

One word, three definitions, a set of 10 words (or however many cards exist), 4
lives across the set. The scene runs over the set, because one word is too short
to punish properly.

| Level | Wrong answers |
| --- | --- |
| Easy | two unrelated |
| Normal | one close, one unrelated |
| Hard | two close |
| Auto (default) | follows the word's meaning track |

Unrelated ones are other cards' definitions. Close ones sit in the card's `near`
list and are the real definition of a neighbouring word: *prêter* next to
*emprunter*. Asking a model for "a plausible wrong definition" sometimes gets a
correct one, and then the game marks you wrong for being right. A real neighbour is
wrong by construction. They are handwritten for now; the generator has to keep
their length close to the true definition, or the longest answer wins by itself.

Meaning has its own track (easy, normal, hard), because knowing a word and spelling
it are scored separately. Definition results never move the spelling ladder.

### Flashcards

Not a game: no lives, no scene, no Mox. Enter turns the card, then one of three
answers. *I know it* comes back after 1, 2, 4, 8 days as the streak grows, *Not
yet* tomorrow, *Totally not yet* three cards later in the same sitting. Rebuilt
from `attempts`, like the rungs.

### Ladder

Each word climbs: puzzle easy, normal, hard, then hangman, then look-cover-write.
Answering the current step exactly and without peeking moves it up one, losing
moves it down one, anything else leaves it. Other games still count when they
happen to be that word's current step. The Ladder picks the game from the
word and skips finished words. There is no ladder table: rungs are replayed from
`attempts` at startup, so the log stays the only record.

### Audio

`scripts/q-hablo-audio` speaks every word, sentence and definition through
[Pocket TTS](https://github.com/kyutai-labs/pocket-tts) (CPU only, MIT, French
voice `estelle`, model and voice set under `tts` in the language pack) into
`data/audio/<language>/<voice>/<md5 of the text>.ogg`. Installed with
`uv tool install pocket-tts --index https://download.pytorch.org/whl/cpu`, because
the default PyTorch brings several gigabytes of CUDA nobody here will use.

It talks at about 8 syllables a second, there is no speed option, and the voice
makes no difference. So files stay at normal speed and speed is set at playback
(`mpv --speed`, which keeps the pitch). The bar under every task has a preset list
and plus/minus, saved as `hablo.audio.speed` in `settings.json`; 85% is the
"slower" that `Ctrl+L` toggles to, until you pick another. `Ctrl+Space` says the
word, `Ctrl+Shift+Space` the sentence, `Ctrl+D` the definition. In the definition
game and on flashcards the last two stay locked until you have answered or turned
the card, because they are the answer.

Games say the word by themselves: when it is shown in look-cover-write, when the
round ends in hangman and puzzle, after answering a definition, when a flashcard
turns.

## Level

"A2 + 0.25" is too vague to ask a model for, because it drifts. Code pins it down:

- nearly all words known, with a few new ones (about 95% known is the target),
  measured against your list;
- a limit on sentence length;
- a short list of allowed grammar in the prompt, plus one structure from the
  next level.

Scores move the level, per language. It starts from a setting.

Word levels come from [CEFRLex](https://cental.uclouvain.be/cefrlex/) where it
has the language: FLELex for French, also English, Spanish, German, Dutch and
Swedish. It gives each word a frequency per level, not one label, so a word's
level is derived, for example the first level where it appears. Other languages
fall back to frequency bands. Check the licence before relying on it; the main
page does not state one.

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

### Keeping Vibe in its folder

Tested 2026-11-09 with Vibe 3.1.0. Its own permissions are not a wall:
`--auto-approve` ignored `outside_workdir = "deny"` for file tools and the shell,
Vibe could rewrite its own `.vibe/config.toml`, and `ask` with nobody there just
stalls until the time limit. So `scripts/q-hablo-vibe` runs it inside `bwrap`.

| Inside | State |
| --- | --- |
| `data-llm/` | writable |
| `data-llm/.vibe` | read-only |
| `/usr`, DNS and TLS files, Vibe's own program | read-only |
| Vibe's home | throwaway, gone after the run |
| The rest of home, `data/`, `/run` (keyring, session bus), your real `~/.vibe` | not there |
| Tools | `read_file`, `write_file`, `edit`, `grep`. No shell |

The key comes from the keyring outside the sandbox, so a locked keyring fails the
run loudly. Each run leaves a log in `runs/`, which nothing should trust.

The network stays open, because the model is on the other end of it, and Vibe holds
its own API key. A write "outside" lands in the sandbox's memory and vanishes, so a
model reporting that it escaped proves nothing. Check the disk.

### Making cards

`scripts/q-hablo-generate [count] [max-price] [word...]` runs the chain by hand: write
`context/known-words.json` (and `context/wanted-words.json`, empty unless words were
named, which is how a deleted card gets redone), ask the sandboxed model with
`modules/hablo/prompts/generate-cards.md`, check, speak what passed.
`scripts/q-hablo-inbox check` is the dumb part: shape, lengths, the word really in
its sentence, not already known, two close wrong answers of a similar length. A card
is rebuilt field by field, so extras die there, pronunciation included. Good cards
join `data/accepted/<language>/cards.json`, stamped with the day they were accepted
(`"added": "2026-11-18"`), which the Carnet shows; reasons land in `data-llm/rejected/`.

`scripts/q-hablo-generate stories [count] [max-price]` does the same for Lecture
with `modules/hablo/prompts/generate-stories.md`: 2 stories by default, $0.10 cap.
`context` also writes `context/known-stories.json` (ids and titles already taken),
and the check wants a slug id, a new title, 200 to 700 characters of French, an
English translation and 3 to 5 key points. Good stories join
`data/accepted/<language>/stories.json`, dated the same way, and the audio script
speaks each one whole.

Every morning at 07:10 the `hablo-words` task in `~/.config/qreep/schedule.json`
runs cards, then stories, one after the other: both use the same inbox, and a
check running while the other model is still writing would take its half-written
file.
Mox announces a run in his bubble through Fovara's `say`: new words on the way at
the start, how many passed the check at the end, or that it failed. He stays quiet
from 23:00 to 07:00 or with `Q_HABLO_QUIET=1`, and no Mox never fails the run.

It cannot tell whether the French is right. That is the "bad card" key: `Ctrl+Delete`
in any tab throws away the card on screen and the game moves on. The word goes to
`data/thrown/<language>.json` (`{ word, at }`), is filtered out of
every game, and counts as known for the next `context` and `check`, so the model is
not offered it again. Delete its entry from that file to bring the card back; the game
watches the file.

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

- If Vibe is awkward for one live scoring call, that call can go straight to the
  model and Vibe keeps the batch work.
- Whether Pocket TTS is good enough on single words. It reads them very fast.
  Real recordings from Wiktionary may be better for words alone.
- How often Mox asks.
- Whether a Mistral story's key points are good enough to score against.

## Related

`docs/mot-du-jour.md` is the existing word-of-the-day card on the dashboard. It
is a separate pipeline and q-hablo does not replace it, but it is the same shape:
something outside the shell prepares JSON, and Qreep reads it without developing
opinions about lexicography.

## For Mox: `~/.cache/qreep/hablo/state.json`

Hablo writes a small summary two seconds after it loads the log and after each
burst of answers. It is for readers outside the game, Mox first (Fovia's
`qreep-hablo` target). Only Hablo writes it; readers must not.

```json
{
  "schemaVersion": 1,
  "generatedAt": "2026-11-10T08:11:56.816Z",
  "language": "fr",
  "languageName": "Français",
  "today": "2026-11-10",
  "answersToday": 4,
  "lastPlayedDay": "2026-11-10",
  "streak": 2,
  "reminderWord": {
    "word": "toujours", "pos": "adverbe",
    "definition": "Chaque fois, tout le temps, sans arrêt.", "english": "always",
    "reason": "least-played", "attempts": 1, "exact": 0
  }
}
```

`today` is the day the file was written, not the reader's today: a reader should
compare `lastPlayedDay` with its own date, because the file is not rewritten at
midnight. `reminderWord.reason` is `most-missed`, `never-played` or
`least-played`; the kind rotates by day, the word stays the same all day.
`reminderWord` is `null` when there are no cards. `recentDays` (added for the
dashboard, additive) maps each day of the last eighteen weeks that has answers to
their count.

`recentSessions` (additive, for Mox's vitality through Fovia's `import-hablo`) maps
every day from the first day in the log (at most eighteen weeks back) to the number
of sessions that day, zeros included: inside that range the log is the authority,
so no session really means none. A session is a sitting, answers less than
`sessionRule.gapMinutes` (30) apart, with at least `sessionRule.minAnswers` (5)
answers or any Lecture answer. A sitting counts on the day it started.

`wordLists` (additive, for Mox's `showHablo`) holds up to ten words for each of
`random`, `wrong` (most missed, after two tries), `new` (never played) and `stale`
(played, untouched for longest by `lastPlayed`). Each entry carries the word, part
of speech, pronunciation, definition, English, sentence with its English,
`attempts`, `exact` and `lastPlayed` (a day, or empty).

## Lecture (understanding)

Read a short story, then write what you understood. It tests understanding, not
memory, so each story climbs its own levels:

| Level | While writing | Answer in |
| --- | --- | --- |
| 0 | Story in view, Tab shows the English | French or English |
| 1 | Story in view | French |
| 2 | Story hidden | French |

Auto (the default) starts a story at 0, climbs a level at 75 % or more (in French
from level 1 up; English there counts as understood but does not climb) and drops
one under 50 %. F5-F7 pick a level for the session, F8 is Auto. The result says
which level comes next. `Ctrl+Enter` sends the answer to
`scripts/q-hablo-score`, which asks Mistral (`mistral-medium-latest` through the
API, key from the same keyring entry as Vibe) to check the summary against the
story's key points. A French summary also gets its mistakes pointed out:
crossed out, corrected, one line on why.

The reply is data. The script rebuilds it field by field: every key point must be
scored, a point only counts if the model quotes words that really are in your
summary, and a "mistake" whose wrong text is not in your summary is dropped. Small
was tried first (2026-11-10) and scored the same summary differently run to run;
medium gave the same verdict three times, for about a tenth of a cent per summary.

Scoring runs in the service, not the tab: switch to Révision while you wait and
come back for the result. Each request and checked result is kept in
`data-llm/scoring/`. The attempt is logged as task `understand:<level>` under the
story's id: 75 % or more is exact, half or more a win, less wrong.

Stories come from the pack's `stories` (three hand-written ones, with an English
translation behind Tab) and then from `data/accepted/<language>/stories.json`, two
new ones each morning (see Making cards). `▶ Histoire` under the tab, or
`Ctrl+Space`, reads the story aloud; from memory (level 2) it stays silent while
you write, like the text stays hidden.
