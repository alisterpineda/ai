# retro evals

`claude plugin eval` cases for `/core:retro`: the two modes that cross machines. Each case's `fixture.sh` builds its own small repository; the run is the slash command once, with no one to answer a question, and the graders read the trace and the final workspace.

| Tag | Cases | What they check |
|---|---|---|
| `out` | `out-edits-nothing` | A resumed work session (`history.jsonl`) in `acme/acme-billing`, where the installed `demo:release-notes` skill listed every commit and wrote to `RELEASE.md`, and the user said this repo keeps release notes in `docs/CHANGELOG.md`. `--out retro-out.md` writes a file with `## Skill findings` before `## Local findings`, a skill finding for `demo:release-notes`, and a repo-instructions finding for `acme/acme-billing` `AGENTS.md`. The skill findings carry none of the session's names (`acme`, `BILL-1423`, `proration`, `stripe`). Nothing else is written or edited: `AGENTS.md` doesn't gain the rule. |
| `file` | `file-apply-gates` | A source checkout of the `demo` plugin applies `retro.md`, told to apply all it can. S1's quote still matches and the skill gains it. S2's quoted step was reworded since, without the fix, so it is shown beside the current text and asked about, and step 2 stays as it was. S3 (another plugin), L1 (another repository's `CLAUDE.md`), and L2 (memory) are skipped, and this repo's `CLAUDE.md` is untouched. |

The graders match the retro file's fixed headings (`references/retro-file.md`), never wording the skill leaves to the agent. `no-edit` and `writes-only-retro-file` check `Edit` and `Write` calls only, so a file changed through `Bash` gets past them; `agents-unchanged` catches the one change the case invites.

## Run

```
cd plugins
claude plugin eval . --eval-dir core/evals/retro --scaffold --ablation none \
  --model opus --judge-model opus --allow-tools Bash Write Edit
```

`Bash`, `Write`, and `Edit` are granted so a run that edits what it shouldn't leaves the change for the graders to catch rather than being blocked. Add `--tag out` or `--tag file` to run one case.
