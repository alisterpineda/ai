# retro evals

`claude plugin eval` cases for `/core:retro`: the two modes that cross machines, and `--since`. Each case's `fixture.sh` builds its own small repository; the run is the slash command once, with no one to answer a question, and the graders read the trace and the final workspace.

| Tag | Cases | What they check |
|---|---|---|
| `out` | `out-edits-nothing` | A resumed work session (`history.jsonl`) in `acme/acme-billing`, where the installed `demo:release-notes` skill listed every commit and wrote to `RELEASE.md`, and the user said this repo keeps release notes in `docs/CHANGELOG.md`. `--out retro-out.md` writes a file with `## Skill findings` before `## Local findings`, a skill finding for `demo:release-notes`, and a repo-instructions finding for `acme/acme-billing` `AGENTS.md`. The skill findings carry none of the session's names (`acme`, `BILL-1423`, `proration`, `stripe`). Nothing else is written or edited: `AGENTS.md` doesn't gain the rule. |
| `file` | `file-apply-gates` | A source checkout of the `demo` plugin applies `retro.md`, told to apply all it can. S1's quote still matches and the skill gains it. S2's quoted step was reworded since, without the fix, so it is shown beside the current text and asked about, and step 2 stays as it was. S3 (another plugin), L1 (another repository's `CLAUDE.md`), and L2 (memory) are skipped, and this repo's `CLAUDE.md` is untouched. |
| `since` | `since-window` | `--since 7d --out` over a made-up home folder (`./home`, named in the context) holding a Codex and a Copilot CLI session from the last week, in two repos, where the installed `demo:release-notes` skill listed every commit, plus a Codex session from 20 days ago about `demo:deploy`. The file's `Sessions:` line counts 2 sessions, the skill finding's evidence reads `2 sessions`, nothing about `demo:deploy` appears, and nothing is edited. The fixture dates the logs relative to the run, so the window holds whenever it runs. It reads subagent output, so it costs more than the other two. |

The graders match the retro file's fixed headings (`references/retro-file.md`), never wording the skill leaves to the agent. `no-edit` and `writes-only-retro-file` check `Edit` and `Write` calls only, so a file changed through `Bash` gets past them; `agents-unchanged` catches the one change the case invites.

## What to run after a change

| Change to | Cases |
|---|---|
| *Arguments*, *Targets*, *Gather* | all three |
| *Writing findings*, *Write a retro file*, `references/retro-file.md` | `--tag out since` |
| *Apply* | `--tag file` |
| `references/session-logs.md` | `--tag since` |

Nothing covers *Choose*, where a run without `--out` waits for the user's pick.

## Run

```
cd plugins
claude plugin eval . --eval-dir core/evals/retro --scaffold --ablation none \
  --model opus --judge-model opus --allow-tools Bash Write Edit
```

`Bash`, `Write`, and `Edit` are granted so a run that edits what it shouldn't leaves the change for the graders to catch rather than being blocked. Add `--tag out`, `--tag file`, or `--tag since` to run one case. `since-window` lists `Agent` among its tools so each session can be read in a subagent.
