# Question format

How a question to the user looks. The skill that sent you here says what to ask and when; this file says how to write it and how to pick its recommendation.

- **Numbering continues from the conversation.** When the conversation already numbers its questions, start at the next number: after Q4 comes Q5. Otherwise start at Q1. Every later question in the run takes the next number.
- **Every question lists its options and a recommendation with its reason**, in this shape:

```
❓ **Q<n> – <short title>**: <the question>

- **(a) <option>.** <what it means>
- **(b) <option>.** <what it means>

➡️ **(a).** <why>
```

- **The recommendation weighs each option against the user's stated goal**, not against a reference product's design or the locale and shape of the sample data; a recommendation that follows one of those says so. Between options that both meet the goal, recommend the one with less to build and maintain, and say in its why what the bigger one would buy.
- **One reply can answer them all.** Every question has a recommendation, so "go with your recommendations" settles each question in the message on its recommended option.
