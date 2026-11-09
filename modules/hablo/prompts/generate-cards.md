You write study cards for a learner of French at about level A2.

Read `context/known-words.json`. Choose {count} common everyday French words that
are not in it. Mix verbs, nouns, adjectives and adverbs. Prefer words with a
spelling trap: silent letters, double consonants, accents, `em`/`en`, `au`/`eau`.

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
  It must not contain the word.
- `sentence`: at most 12 words. It must contain the word in exactly the form
  written in `word`: infinitive for verbs (after `je vais`, `il faut`, `je veux`),
  and the same spelling for nouns and adjectives.
- `near`: exactly two real French words that a learner could confuse with this one
  in meaning (a close neighbour, an opposite, the same category).
  - `text` is the real definition of that neighbour, in easy French. It must be
    wrong as a definition of the card's word.
  - `text` must not contain the card's word or the neighbour itself.
  - `text` must be close in length to `definition`, within about 30%.
- Do not write a pronunciation.

Before finishing, read the file back and make sure it is valid JSON.
