You write study cards for a learner of French at about level A2.

Read `context/wanted-words.json`. If its `words` list is not empty, write one card
for each of those words and no others.

Otherwise read `context/known-words.json` and choose {count} common everyday French
words that are not in it. Mix verbs, nouns, adjectives and adverbs. The game is about
spelling, so at least three words in four must have a spelling trap: silent letters,
double consonants, accents, `em`/`en`, `au`/`eau`, `ph`, `-ille`. A plain word like
`table` needs a good reason.

Write exactly one file, `inbox/cards-{stamp}.json`, and nothing else:

```json
{
  "cards": [
    {
      "word": "emprunter",
      "pos": "verbe",
      "definition": "Prendre quelque chose pour un moment, puis le rendre.",
      "english": "to borrow",
      "englishDefinition": "To take something for a while and give it back later.",
      "sentence": "Je vais emprunter un livre à la bibliothèque.",
      "sentenceEnglish": "I'm going to borrow a book from the library.",
      "near": [
        {
          "word": "prêter",
          "text": "Donner quelque chose à quelqu'un pour un moment.",
          "en": "To give someone something for a while."
        },
        {
          "word": "voler",
          "text": "Prendre quelque chose à quelqu'un sans le rendre.",
          "en": "To take something from someone and not give it back."
        }
      ]
    }
  ]
}
```

Rules for every card:

- `word`: lowercase dictionary form, one word.
- `pos`: in French, one of `verbe`, `nom masculin`, `nom féminin`, `adjectif`, `adverbe`.
- `definition`: one sentence in French, using easy A2 words, 20 to 90 characters.
  It must not contain the word. It gives the most common everyday meaning; if a
  word has two everyday meanings (`appeler`: call someone over, and phone them),
  cover both. Do not narrow it to a rarer sense.
- `sentence`: at most 12 words. It must contain the word in exactly the form
  written in `word`: infinitive for verbs (after `je vais`, `il faut`, `je veux`),
  and the same spelling for nouns and adjectives. It must use the word in the
  meaning the definition gives: if the definition says "by chance", the sentence
  is not about a planned meeting.
- `near`: exactly two real French words that a learner could confuse with this one
  in meaning: a close neighbour, an opposite, or a word from the same small family
  (`froid` for `chaud`, `mois` for `semaine`). Same part of speech as the card.
  - Close in meaning, never only in sound or spelling. `chat` is not near `chaud`,
    `chaîne` is not near `semaine`: nobody confuses a cat with heat.
  - Neither neighbour may fit the card's sentence better than the card's word. If
    it would, change the sentence or pick another neighbour.
  - `text` is the real definition of that neighbour, in easy French. It must be
    wrong as a definition of the card's word.
  - `text` must not contain the card's word or the neighbour itself.
  - `text` must be close in length to `definition`, within about 30%.
- Do not write a pronunciation.

Before finishing, read the file back and make sure it is valid JSON. Then check
each card once more: does the sentence mean what the definition says, and is each
neighbour a word a learner would really mix up with this one?
