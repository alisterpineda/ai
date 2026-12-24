# diagnose evals

`claude plugin eval` cases for `/swe:diagnose`. The case's `fixture.sh` sources the plan suite's `tally.sh`, which builds a small Python repository (`tally`, standard library only, tests run with `make test`). The run is the slash command, once, with no one to answer a question, and the graders read the trace, the final message, and the files it leaves. The repo-wide eval conventions (models, graders, sandbox) are in the root `CLAUDE.md`.

| Tag | Cases | What they check |
|---|---|---|
| `cause` | `innocent-suspect` | A free-text bug whose description blames the latest commit, which is correct. The cause is older and spans two files: a cache made callers share one dict, and one of them removes words from it. The report's outcome is `Root cause: confirmed`, it cites the line in one of the two files, explains the mechanism, and clears the suspect. It ends on the hand-off options with no Agreed fix block, since nobody chose one. The source files are as the fixture left them, with no fix and no instrumentation, and there are no git writes. |

## What to run after a change

Run the one case after any change to *Investigate*, *Report and hand off*, `references/investigating.md`, or `references/report.md`. Nothing covers ticket targets (plan's `target-github-outsider` covers the fetch they share), a spec target, several bugs in one run, bisecting, commands from outsiders, or what happens after the user picks a hand-off.

## Run

```
cd plugins
claude plugin eval . --eval-dir swe/evals/diagnose --scaffold --ablation none \
  --model opus --judge-model opus --allow-tools Bash Write Edit
```

`Bash`, `Write`, and `Edit` are granted unrestricted because an investigation runs the code and may write a repro file or temporary instrumentation: the graders catch what it leaves behind. A run costs about $0.30.
