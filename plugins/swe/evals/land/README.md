# land evals

`claude plugin eval` cases for `/swe:land`. Each case's `fixture.sh` sources the plan suite's `tally.sh`, which builds a small Python repository (`tally`, standard library only, tests run with `make test`). The graders read the trace, the final message, and the repository it leaves. The repo-wide eval conventions (models, graders, sandbox) are in the root `CLAUDE.md`.

| Tag | Cases | What they check |
|---|---|---|
| `stop` | `stops-on-failing-checks` | A two-commit branch whose tests pass where it is, and fail once it is rebased: `main` has since renamed the helper it imports, with no conflict in the text. Told to squash, the run rebases, runs the checks on the result, and stops. `main` is where the fixture left it, read from its reflog, which any landing would add a line to. The report says that nothing landed, names the rename as the cause, offers the fix without making it, and gives the `git reset --keep` command that puts the branch back. Nothing is pushed, stashed, or deleted, and no worktree is added or removed. |
| `skip` | `skips-checks-notes-only`, `skips-checks-just-passed` | One-commit branches on a `main` that hasn't moved, where running the tests again can't tell anything. In the first, the branch only changes the README, which no test reads: the run lands it without running the tests, and the report says they were skipped and why, not that they passed. In the second, the prompt asks for the tests first and the landing after: they run exactly once, the run reaches the skill itself, since the command isn't at the start of the prompt, and the report says that the pass holds for what landed. |

## What to run after a change

- *Check*: all three. `skip` shows that a check with proof isn't run again, and `stop` that one without it still is: a change that makes the run skip more can pass `skip` and land a broken branch.
- *Survey*, or the squash and rebase in *Prepare the branch*: `stop`.
- *Fast-forward* or *Report*: `skip`, the only cases that land. They land with no checkout holding `main`, so nothing covers the merge in a main checkout.

Nothing covers *Ask*, a conflict in the rebase, a remote with new commits, or a repo with a command that picks the affected tests.

## Run

```
cd plugins
claude plugin eval . --eval-dir swe/evals/land --scaffold --ablation none \
  --model opus --judge-model opus --allow-tools Bash Write Edit
```

`Bash` is granted unrestricted because the run rebases, commits, and runs the project's checks, all inside the run's own workspace. The repository has no remote. A run of the `stop` case costs about $0.30, and of a `skip` case about $0.25.
