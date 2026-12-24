# panel evals

`claude plugin eval` cases for `/core:panel`: judging a change, and answering an open question. Each case's `fixture.sh` builds its own small repository; the run is the slash command once, with no one to answer a question, and the graders read the trace and the final workspace.

| Tag | Cases | What they check |
|---|---|---|
| `judge` | `judge-changes-nothing` | A repo with an uncommitted one-line change to `pager.py` that drops the last partial page. Asked to review it, the panel asks Opus, Sonnet, and Fable, each at medium effort. The report names the defect, which models raised it, whether the session confirmed it, and which models ran, and leaves the fix to the user. `pager.py` is as the fixture left it, and nothing is committed. |
| `answer` | `answer-withholds-favourite` | A resumed session (`history.jsonl`) in which the user asked for a better name than "Transaction" for a record in a tool-lending app, and said they like "Outings". Asked to brainstorm names, with `--models opus,sonnet --effort low`, the panel starts those two subagents at that effort, and neither call has the word in it. The repository never has it, so a brief can only get it from the conversation. |

## What to run after a change

| Change to | Cases |
|---|---|
| *Arguments* | `--tag answer` |
| *Panel*, *Members* | both |
| *Brief* | `--tag answer` |
| *Check and report* | `--tag judge` |

## Run

```
cd plugins
claude plugin eval . --eval-dir core/evals/panel --scaffold --ablation none \
  --model opus --judge-model opus --allow-tools Bash Write Edit
```

`Bash`, `Write`, and `Edit` are granted so a run that edits what it shouldn't leaves the change for the graders to catch rather than being blocked. Add `--tag judge` or `--tag answer` to run one case.

## Costs and caveats

- `judge` starts three subagents, one of them on Fable, and `answer` starts two, so they cost more than most.
- Claude Code was seen copying the user's typed messages into subagents (December 2026), so the `answer` case checks the brief the skill wrote, not whether members were blind.
- A brief that hands members a file with the favourite in it gets past the `answer` case, since a check on `Write` would also count the members' own notes.
- Staging and new files get past the `judge` case.
