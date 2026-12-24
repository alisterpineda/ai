# ideate evals

`claude plugin eval` cases for `/core:ideate`: its trigger, and how an interview ends. Each trigger case is a single prompt (`prompt.md`) and one grader that checks whether the `ideate` skill fired; `trigger-grill-me-terse` carries a second, for the question block.

| Tag | Cases | What they check |
|---|---|---|
| `trigger` | `trigger-*` | One request for each way the `description` says to ask: to be grilled, interviewed, stress-tested, to have holes poked in a plan, and to work a decision or a design through together. Each fires `ideate`. |
| `no-trigger` | `no-trigger-*` | One near miss for each thing the `description` leaves out, or a trigger word used for something else: an interview for a blog post, a quiz, a written review with no back-and-forth, stress-testing code, and a single question with a clear answer. None fires it. |
| `ending` | `ending-waiting-on-fact` | A resumed interview (`history.jsonl`) whose last answers leave one decision waiting on an outside fact. The Shared understanding block lists that decision under Open as waiting on that fact, and decides nothing on the model's own. The prompt reads as a stop, so other Open items may appear marked not reached; none may claim to wait on something the user could answer. Its prompt asks for the skill by name, since the history doesn't load it, and an `ideate-fired` grader confirms the skill's current text was in play. |
| `round` | `round-mixed-answers` | A resumed interview whose second round comes back with a reversal of an earlier answer, a skip, two agreements, and one question left out. The next round says that the earlier answer was reversed, recaps what is settled, asks the unanswered question again as Q6, and numbers its new questions from Q8. It has at most five questions, each in the question template. |
| `format` | `trigger-grill-me-terse` | The first round has at most five questions. Every question in it has the question template's fixed marks (`❓ **Q<n> –`, lettered options, and a recommendation that picks one, `➡️ **(`): the same regex swe's suites use. A question that says it can't recommend an option fails. |
| `hard` | subsets of the above | |

Cases run 3 times each.

## What to run after a change

| Change to | Cases |
|---|---|
| The `description` | `--tag trigger --tag no-trigger` |
| *Rounds* | `--tag format round` |
| *Handling answers* | `--tag round ending` |
| *Ending*, *Shared understanding* | `--tag ending` |

The trigger cases read only the `description`, so a change to the body doesn't need them. Nothing covers *The design tree*.

## Run

```
cd plugins
claude plugin eval . --eval-dir core/evals/ideate --ablation none \
  --model opus --judge-model opus --tag trigger --tag no-trigger
```

Swap the tags for `--tag ending` to run the ending case alone; it costs about $0.10 a run.

Use `--tag format` or `--tag round` to run those cases alone.
