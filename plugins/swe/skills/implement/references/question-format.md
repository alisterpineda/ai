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

- **Every recommendation picks an option, as a best guess when it has to.** When the answer is a fact only the user has, or a call only they can make, recommend the option that what you know points to, and say in its why that it is a guess, what it rests on, and what would change it. Never answer the `➡️` with "no recommendation" or "your call".
- **The question is written in the project's terms.** Name things as the codebase, its docs, and the user name them, and check a term against the codebase before using it for something new; coin one only when none exists, and say so. When the options turn on a mechanism, first say in plain words what exists today and why it falls short.
- **The recommendation weighs each option against the user's stated goal**, not against a reference product's design or the locale and shape of the sample data; a recommendation that follows one of those says so. List the option that builds least, such as using what already exists, even when you recommend another. Between options that both meet the goal and would last as the project grows, recommend the one with less to build, maintain, and set up, counting the user's own steps, and say in its why what the bigger one would buy. When you recommend the bigger one, its why says what the smaller one would cost as the project grows. An option the project would have to replace later doesn't meet the goal.
- **One reply can answer them all.** Every question has a recommendation, so "go with your recommendations" settles each question in the message on its recommended option.
