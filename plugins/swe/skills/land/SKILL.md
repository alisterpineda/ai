---
# ── Portable (agentskills.io spec) ──
name: land
description: "Land a local branch on the local default branch without a pull request: rebase it, squash its commits or keep them, run the project's checks that the result still needs, then fast-forward the default branch to it. Works from a worktree or a plain checkout, and never makes a merge commit or pushes. Asks before committing uncommitted work, and whether to squash when a branch has several commits and you didn't say. Usage: /swe:land [squash | keep commits] [branch]. User-invoked only."
compatibility: "Needs git. The commits it makes run the skill swe:commit-message, called by name, or follow the repo's own commit conventions when it is unreachable. Hosts that ignore disable-model-invocation lose the user-only invocation guarantee."

# ── Non-spec extensions, honored by Claude Code and GitHub Copilot ──
# Blocks auto-invocation; only /swe:land works. It suits repos whose owner
# commits straight to the default branch, and the plugin is also installed
# where every change goes through a pull request.
disable-model-invocation: true
argument-hint: "[squash | keep commits] [branch]"

# Maintainer notes (hosts that strip frontmatter never show these to the model):
# - It replaces a request retyped in past sessions ("commit then merge this
#   branch into main via squash"), which runs carried out differently each
#   time: `git merge --squash` in some, a hand-made patch in another.
# - The squash commit is made on the branch, not with `git merge --squash` in
#   the default branch's checkout. That leaves the branch level with the
#   default branch, so git counts it as merged and its worktree can be reused,
#   and it keeps anything staged in the other checkout out of the commit.
# - Squash comes before rebase so a conflict is resolved once, not per commit.
# - <base> is recorded before the default branch is updated, and the rebase
#   uses --onto <base>: updating a diverged default branch rewrites its
#   unpushed commits, and a base worked out afterwards would sweep the old
#   copies into the squash. It counts the remote's commits as not the
#   branch's own, since a branch cut from a remote newer than the local
#   default branch would otherwise have them squashed in as its work.
# - --no-autostash is there because rebase.autoStash and merge.autoStash would
#   stash behind the user's back; --no-rebase-merges because rebase.rebaseMerges would carry
#   merge commits onto the default branch; rebase.updateRefs=false because it
#   would move other local branches. That one is a -c setting because git
#   before 2.38 has no --no-update-refs.
# - Git treats ignored files as expendable: a merge, switch, or rebase that
#   brings in a tracked file at an ignored one's path (a local .env)
#   overwrites it silently. Merge and switch take --no-overwrite-ignore;
#   rebase has no such flag, hence the check before each one.
# - `-c core.editor=true` replaces the GIT_EDITOR=true prefix, which
#   PowerShell can't parse.
# - It has no guard for repos that use pull requests: typing the command is
#   the decision, and nothing leaves the machine.
# - Checks are skipped only with proof. Running all of them every time made the
#   user stop two landings in a row: one on a `main` that hadn't moved, minutes
#   after the same checks, and one that only changed notes. In a third, `main`
#   had moved, and the full run found six failures the rebase had caused, so a
#   rebase that brings commits in voids an earlier pass.
# - The selector is given <main> because one that compares with its own last
#   pass runs everything in a new worktree, which has no pass on record.
---

# Land

Get a branch's commits onto the local default branch in a straight line, with each of the project's checks run on exactly what lands, or proven to hold for it.

ARGUMENTS: $ARGUMENTS

The arguments, if any, say in plain words whether to **squash** or **keep** the commits, and which branch to land.

Running `/swe:land` is the user's request for the rebase, staging the conflicts it resolves, the squash and its commit, and the fast-forward below, so standing instructions against doing those unasked are met. It covers nothing else. Leave these to the user: pushing, stashing, deleting a branch, adding or removing a worktree, and discarding uncommitted changes.

## 1. Survey

Work out, changing nothing but remote-tracking refs:

- `<main>`: the repo's default branch, from its instructions, else `git symbolic-ref refs/remotes/origin/HEAD`, else whichever of `main` and `master` exists locally. Record its SHA.
- `<branch>`: the branch the arguments name, else the current one. `<tip>` and `<original>` are both its full SHA now; `<original>` is the one the user can go back to.
- **The branch's checkout** and **the main checkout**: the directories `git worktree list` shows holding each. Either may be held by none.
- The remote's new commits: fetch `<main>`'s remote, then `git log --oneline <main>..<remote>/<main>`. With no remote, or when the fetch fails, go on with local `<main>`, leave `<remote>/<main>` out of the commands below, and say so in the report.
- `<base>`, where the branch's own commits start: `git merge-base <branch> <main> <remote>/<main>`.
- The commits to land: `git log --oneline <base>..<branch>`. Leave out a merge commit unless `git show --cc --format= <merge>` prints a diff, which means it carries edits of its own.
- Uncommitted changes in the branch's checkout, untracked files included. When no checkout holds `<branch>`, survey the current one instead.

Stop and say why when:

- HEAD is detached and the arguments name no branch.
- `<branch>` is `<main>`.
- There is nothing to land: no uncommitted changes in the branch's own checkout, and no commits or an empty `git diff <base> <tip>`.
- A rebase, merge, or cherry-pick is already in progress in either checkout.
- No checkout holds `<branch>`, and `git status --porcelain --untracked-files=no` prints anything there, staged new files included. Switching would carry those changes onto the branch, so name them.
- The branch contains commits of the remote's that local `<main>` lacks, and local `<main>` can't be updated because it has commits of its own and no checkout holds it. The user has to check `<main>` out first.

## 2. Ask

Ask everything that applies in one message, each question with its options and your recommendation, and wait for the answers. When none applies, go to step 3.

- **No checkout holds `<branch>`**: whether to switch this one to it, where it stays after landing. On a no, stop.
- **Uncommitted changes**: list the files, and ask whether to commit them first. Changes to tracked files have to be committed or moved aside by the user before the branch can land. Untracked files can stay out, but the checks will see them, so a file the branch needs could be missing from `<main>` with every check passing.
- **The remote has new commits**: whether to bring local `<main>` up to date first.
  - When local `<main>` has commits of its own, say that this rebases them onto the remote's. When no checkout holds it either, it can't be updated here: ask whether to land on it as it is.
  - When the branch contains some of the remote's new commits, it can't land without the update: on a no, stop.
- **Several commits, and the arguments don't settle squash or keep**: list them and recommend one. Squash when they are steps or fix-ups towards one change; keep when each stands alone. Count a commit the uncommitted changes would add.
- **A merge commit that carries edits of its own, unless the arguments say squash**: say that keeping the commits drops those edits, and recommend squash.

One commit lands as it is, with no question.

## 3. Prepare the branch

Run everything here in the branch's checkout, except where it says otherwise.

Every commit this skill makes, fixes included, goes through the skill `swe:commit-message`: invoke it by name with the scope given, follow it, then continue here, since its result is never your final message. When it can't be reached, stage the scope's files by name and commit them with a message in the format the repo's instructions or recent history set. One of its rules gives way here: when a hook rejects the commit, don't fix the cause unasked. When it needs something from the user, pass the question on and wait.

1. **Switch**, when no checkout held `<branch>` and the user said to: `git switch --no-overwrite-ignore <branch>`. This is now the branch's checkout, and if it held `<main>`, there is no main checkout any more.
2. **Commit** the uncommitted changes, when the user said to, with the files they agreed to as the scope. Set `<tip>` and `<original>` to the new commit. When a hook rejects it, stop, report why, and offer the fix.
3. **Confirm** that `git status --porcelain --untracked-files=no` prints nothing. Otherwise stop and name the files.
4. **Update `<main>`**, when the user said to. `<base>` stays as step 1 recorded it.
   - Local `<main>` has no commits of its own: in the main checkout, `git merge --ff-only --no-autostash --no-overwrite-ignore <remote>/<main>`. With no main checkout, `git fetch . <remote>/<main>:<main>`.
   - It has some: in the main checkout, `git -c rebase.updateRefs=false rebase --no-autostash <remote>/<main>`. On a conflict, run `git rebase --abort` there.
   - When git refuses or the rebase conflicts, stop and report what it said.
5. **Squash**, when squashing several commits: read `git log <base>..<tip>` for the why, run `git reset --soft <base>`, and commit with the index as it is as the scope. The message describes the combined diff, not the steps that led to it, and needs no approval. When a hook rejects it, run `git reset --soft <tip>`, stop, report why, and offer the fix. On a yes, make the fix, commit it, set `<tip>` to that commit, leave `<original>` as it is, and squash again.
6. **Rebase**: `git -c rebase.updateRefs=false rebase --no-autostash --no-rebase-merges --onto <main> <base>`.

Before each rebase, in the checkout it runs in, list the files it would bring in: `git diff --name-only --diff-filter=A HEAD <the commit rebased onto>`. When one already exists on disk there, it is an ignored or untracked file the rebase could overwrite: stop and name it.

When step 6's rebase stops on a conflict, read what each side was doing, from the commits and not only the markers. Then:

- **Both changes can be kept as they are** (two additions side by side, edits to separate parts of a line): resolve it, note it for the report, stage the file by name, and continue with `git -c core.editor=true rebase --continue`.
- **The sides want different behavior**, or you can't tell: leave the rebase stopped, show the user both sides with your recommendation, and wait. If they'd rather not land, run `git rebase --abort` and stop. A choice that leaves a commit empty drops it from the commits meant to land.

This step is done when `git log --oneline <main>..<branch>` lists exactly the commits meant to land. When it lists none, their changes were already on `<main>`: go to step 5, and say so in the report.

## 4. Check

Find the project's checks (test, lint, typecheck, build) in the repo's instructions, package scripts, Makefile, or CI config. Skip a check only on one of these proofs, and run every other one in the branch's checkout. When you doubt a proof, run the check.

- **It already passed on this content**: you saw it pass earlier in this conversation, and nothing it reads has changed since. An edit, a file left out of the commits, and a commit the rebase brought in are changes; committing or squashing the same content is not. Passes of a check's parts add up: when a full run failed in one test file only, and a fix to that file alone made it pass, the whole check is proven.
- **It reads nothing the branch changes**: no file in `git diff --name-only <main> <branch>` can affect its result. Go by what the check reads, not by the kind of file: some repos lint or test their Markdown.

Where the repo's instructions say which checks a change needs, follow them. When the repo has a command that picks the tests a change affects, run that, with `<main>` as the commit it compares with. Without one, run a check whole instead of picking its tests yourself.

Before running anything, tell the user in a line or two which checks you run, which you skip, and why.

- **All pass or are proven**: when step 3 resolved a conflict no check exercises, try the merged code yourself. Then go to step 5.
- **One fails**: `<main>` stays where it is. Find out whether `<main>` fails too: `git switch --detach <main>`, run the failing check, `git switch <branch>`. Then stop: report the failure, which side it comes from, and the fix you'd make, and offer to make it. On a yes, make the fix, commit it (amended into the squashed commit when there is one), and run this step again.
- **A test only runs out of time**: run its file again by itself, once. When it passes, the check has passed; otherwise it has failed.
- **One leaves tracked files modified**, such as a formatter: it has failed, and the edits it made are the fix. Stop, skip the comparison with `<main>`, list the files, and offer to commit them the same way.
- **One can't run** (it needs a simulator, a device, a service, or access you don't have), **or the project has none**: say which, and ask whether to land anyway.

## 5. Fast-forward

In the main checkout, run `git merge --ff-only --no-autostash --no-overwrite-ignore <branch>`. With no main checkout, run `git fetch . <branch>:<main>` instead.

- **Refused because it would overwrite local files**, ignored ones included: stop, and name the files and the checkout they are in. Every other uncommitted change there is fine, and stays.
- **Refused because it isn't a fast-forward**: `<main>` moved while you worked. Set `<base>` to `git merge-base <main> <branch>`, and go back to step 3's rebase.

Done when `git rev-parse <main> <branch>` prints the same SHA twice.

## 6. Report

Send this as plain markdown with no code fence around it, leaving out each line that doesn't apply:

````
Landed `<branch>` on `<main>`: <commits landed> commit(s), <squashed from <commits squashed, a fix for a hook included> | commits kept<, plus <n> fix>>.

- `<short sha>` <title> <one line per commit landed; for a squashed one, its body too>

Checks: <each check that ran, and its result; one that failed first, and the fix; each one skipped, and its proof, adding "not known to pass on `<main>`" when it reads nothing the branch changes and you haven't seen it pass there; each that couldn't run, and why; what you tried by hand>
Conflicts resolved: <file: what each side changed, and how both were kept or which one the user chose>
Remote: <not fetched, and why | <main> updated from it first; its old SHA when its own commits were rebased | still ahead by <n> commits, as you chose>
Uncommitted: <files left out, or left alone in the main checkout>
Checkout: <the directory switched to <branch>, and what it held before>

The branch was at `<short original>` before; `git branch <new name> <short original>` brings the original commits back. <only when its commits were rewritten>

To push<, which also sends <n> earlier commits that were only on local <main>>:
```
git push <remote> <main>
```
````

When you stop without landing while the branch or `<main>` differs from where it started, say:

- that nothing landed, and whether `<main>` was updated from the remote, with its old SHA;
- what state the branch is in;
- how to put the branch back: `git reset --keep <short original>` in its checkout, after `git rebase --abort` when a rebase is still stopped.
