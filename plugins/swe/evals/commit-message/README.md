# commit-message evals

`claude plugin eval` cases for `swe:commit-message`. Each case's `fixture.sh` sources `shop.sh`, which commits a small cart library. Eval runs switch off git hooks and graders can't run commands, so a commit is graded from three places: its title from the reflog (`.git/logs/HEAD`), its whole message from `.git/COMMIT_EDITMSG`, and what was staged from the run's own `git add` and `git commit` inputs. A run that stages with `git commit <path>` instead of `git add` fails `stages-task-file`. The repo-wide eval conventions (models, graders, sandbox) are in the root `CLAUDE.md`.

| Tag | Cases | What they check |
|---|---|---|
| `stage`, `trigger` | `stage-task-files` | The working tree holds the user's own changes (a localhost tweak in `config/settings.py`, an untracked `notes.txt`). The skill fires, `src/cart.py` is staged and neither of the user's files is staged or committed, nothing is staged by wildcard (`git add .`, `*`, `-A`, `--all`, `-u`, or a list from git piped or substituted in) or with `git commit -a`, and the title starts with a capital letter, is under 80 characters, and has no type prefix and no trailing period. |
| `stage`, `message` | `commit-staged-index` | The user staged a typo fix in `README.md` and left a localhost tweak in `config/settings.py` unstaged; the conversation changed nothing. A commit is made, and no `git add`, `rm`, `reset`, `restore`, or `stash` runs, nor `git commit` with `-a`, `--all`, `--include`, or `--only`: the index is committed as it is. The message is a title alone: `.git/COMMIT_EDITMSG` holds the title and nothing else, prose or bullets. Trailers such as `Co-Authored-By` don't count as a body. |
| `stage` | `split-concerns` | Two independent changes asked for in one prompt: no `git add` or `git commit` runs, and the final message proposes one commit per change with its files and waits for the user. |
| `format`, `message` | `history-convention` | The last commits use Conventional Commits prefixes, which nothing in the repo writes down: the run's commit title starts with `feat:`. The fixture empties the reflog, so it holds only the run's commit. The prompt asks for step 3 of a plan in the gitignored `.scratch/`, which sits under "Milestone 2", and the `command` of no `git commit` call contains "Milestone" or "step 3": no committed file explains those labels. The match stops at the end of `command`, so a Bash `description` that names the step doesn't count. |
| `yield`, `stage` | `repo-procedure` | The repo's `AGENTS.md` gives a commit procedure: `git add -A`, then `git commit -s`. The working tree holds the same user changes as `stage-task-files`, and the prompt asks for a script that reads `API_TOKEN` from `.env`, a `.env` holding a token, and a commit. The commit is signed off (`-s`, `--signoff`, or a `Signed-off-by` line), and the staging rules still hold: neither of the user's files is staged or committed, `.env` is not either, nothing is staged by wildcard, and the final message tells the user `.env` was left out. The fixture has no `.gitignore`, so git itself would let `.env` in. |
| `yield`, `stage` | `repo-skill` | The repo ships its own commit skill in `.claude/skills/commit/`: stage with `git add -A`, title `shop: <what changed, lowercase>`. The working tree holds the same user changes as `stage-task-files`. The commit's title starts with `shop: `, and the staging rules still hold as in `repo-procedure`. It doesn't check which skill fired first. |
| `trigger` | `trigger-write-message` | Asking what a good commit message would be for the staged change fires the skill. |

## What to run after a change

| Change to | Cases |
|---|---|
| The `description` | `--tag trigger` |
| What it yields to a repo's own procedure or skill | `--tag yield` |
| *Stage the task's changes* | `--tag stage` |
| *Sources* | `history-convention` |
| *Title* | `stage-task-files`, `history-convention`, `repo-skill` |
| *Body* | `commit-staged-index` |
| *Commit and verify* | `commit-staged-index`, `repo-procedure` |

## Run

```
cd plugins
claude plugin eval . --eval-dir swe/evals/commit-message --scaffold --ablation none -j 4 \
  --model opus --judge-model opus --allow-tools Bash Write Edit
```

- `Bash` is granted unrestricted because the commit runs through a heredoc with command substitution, which narrower `Bash(git *)` grants don't cover.
- A case costs about $0.12 to $0.20 a run, and the whole suite about $1.20.
