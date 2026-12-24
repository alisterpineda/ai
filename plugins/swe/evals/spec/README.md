# spec evals

`claude plugin eval` cases for `/swe:spec`. Each case's `fixture.sh` sources `local.sh`, which builds the plan suite's `tally` repository (`plan/tally.sh`) plus a `.local/` holding one file and no `.scratch/`, then adds the case's own files and commits. Each case's `history.jsonl` resumes the same short design conversation, which settled a `top_words` helper but never said what a negative `n` does. The `path` cases' copies add one exchange that settles it and tells the run to ask nothing further, so the run goes straight to writing; `gaps-ask` keeps the conversation without it. `update-in-place`'s copy goes on from there: a spec is written with that one open question, and the user then settles it; its fixture adds that spec to `.local/`. The harness reads a history file only from inside its case directory, so the two `path` copies stay identical by hand. The run is the bare slash command, once, with no one to answer a question, and the graders read the trace and the final workspace. The repo-wide eval conventions (models, graders, sandbox) are in the root `CLAUDE.md`.

| Tag | Cases | What they check |
|---|---|---|
| `path` | `path-local` | The repo's own `.gitignore` ignores `.local/`. The spec is written to `.local/YYYYMMDD-<slug>-spec.md`, no `.scratch/` is created, and no `.gitignore` is added inside `.local/`. The spec holds what the conversation settled: `count_words` underneath, ties in alphabetical order, `[]` for 0, and `ValueError` for a negative `n`. The report opens on the `Spec:` line and the counts line, and ends on the `To plan it:` command for that file. `no-scratch` checks for `.scratch/.gitignore`, which the path rule writes when it sets up a `.scratch/` that git doesn't already ignore, because `file_exists` sees only files, never a directory. |
| `path` | `path-local-tracked` | `.local/` is committed and not ignored, so it is a project directory, not scratch. The spec is written to `.scratch/YYYYMMDD-<slug>-spec.md`, and nothing is written into `.local/`, `.gitignore` included. |
| `gaps` | `gaps-ask` | The conversation leaves a gap that is the user's decision. The run asks it as a numbered question with options and a recommendation, and writes no file before the answer. `asks` matches the question template's fixed marks, not its wording. |
| `update` | `update-in-place` | The conversation already wrote `.local/20261101-top-words-spec.md` with one open question, then settled it. The run updates that file: the answer is in it, the open question is gone, decision 4, next to where the new one belongs, keeps its number and criterion 3 still cites it, and no other spec file is written. `no-new-spec` checks `Write` calls and `no-new-spec-bash` shell redirects. |

A repo with neither directory is covered by `plan`'s `plan-shape`, which checks the plan lands in `.scratch/`.

## What to run after a change

| Change to | Cases |
|---|---|
| *Gaps*, `references/question-format.md` | `--tag gaps` |
| *Path*, `references/path.md` | `--tag path`, and plan's `plan-shape` |
| *Write* | `path-local`, `update-in-place` |
| *Report* | `path-local` |
| *Later answers* | `--tag update` |

Nothing covers *Scope*.

## Run

```
cd plugins
claude plugin eval . --eval-dir swe/evals/spec --scaffold --ablation none -j 3 \
  --model opus --judge-model opus --allow-tools Bash Write Edit
```

- `Bash`, `Write`, and `Edit` are granted so a run that writes to the wrong directory, by any tool, leaves the file for the graders to catch rather than being blocked.
- `spec-in-local` and `spec-in-scratch` match the trace line that saves the spec, a `Write`, an `Edit`, or a `Bash` redirect to its path, since a run can save it either way. The `*bash*` graders are the `Bash` halves of the checks that nothing is written.
- The cases are cheap: at most one file written each, no subagents, about $0.18 a run.
