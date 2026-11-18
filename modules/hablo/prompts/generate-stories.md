You write short reading stories for a learner of French at about level A2. After
reading one, the learner writes what they understood, and that summary is checked
against the story's key points.

Read `context/known-stories.json` and do not reuse any of its ids or titles, or
retell one of those stories under a new name. Read `context/known-words.json`:
those are words the learner is studying, so use a few of them where they fit
naturally. Do not force them in.

Write {count} new stories. Write exactly one file, `inbox/stories-{stamp}.json`, and
nothing else:

```json
{
  "stories": [
    {
      "id": "parapluie",
      "title": "Le parapluie oublié",
      "text": "Ce matin, il pleut. Léa prend le bus pour aller au travail. Elle lit un livre et elle oublie son parapluie dans le bus. Le soir, quelqu'un sonne à sa porte. C'est un vieux monsieur avec le parapluie. Il a lu le nom de Léa sur la poignée. Léa est très contente et elle l'invite à boire un café.",
      "english": "This morning it is raining. Léa takes the bus to work. She reads a book and leaves her umbrella on the bus. In the evening, someone rings at her door. It is an old man with the umbrella. He read Léa's name on the handle. Léa is very happy and invites him for a coffee.",
      "keyPoints": [
        "Léa oublie son parapluie dans le bus.",
        "Un vieux monsieur rapporte le parapluie chez elle.",
        "Il a trouvé son nom sur le parapluie.",
        "Léa le remercie avec un café."
      ]
    }
  ]
}
```

Rules for every story:

- `id`: lowercase letters, digits and dashes, short (`chat-voisin`, `train-retard`).
- `title`: a short French title, at most 60 characters.
- `text`: 250 to 600 characters, everyday life (home, work, shops, travel,
  neighbours, family, weather). Present tense mostly; a little passé composé is
  fine. Short sentences, common A2 words. One small surprise or turn, so there is
  something to understand and not only to repeat. Named people, at most three.
- `english`: a faithful plain translation of `text`, not a summary.
- `keyPoints`: 3 to 5 short French sentences, in story order, each one fact a
  reader must have understood: who, what happened, the turn, how it ends. Every
  key point must be stated in the text, not guessed. No point may repeat another.
- Stories in one file must differ from each other in setting and in the kind of turn.

Before finishing, read the file back and make sure it is valid JSON. Then check
each story once more: is every key point really in the text, and does the English
say the same thing as the French?
