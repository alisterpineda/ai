# All slices

Build every unfinished slice of a plan, one at a time, each in its own subagent, the **slice runner**. You are the coordinator: you start the runners, check what each one leaves, and carry its questions to the user. You build, review, fix, and commit nothing yourself. `SKILL.md`'s invariants hold here; its steps 2 to 8 are the runners', except where this file sends you to one.

The runners can't see what the user says here. When the user says, before the run, during it, or after its summary, that they checked an entry under the plan's `## Check by hand`, remove it yourself, as `SKILL.md` step 8 says.

## 1. Check that the run can start

Take these in order. A stop changes nothing, and its message gives the reason.

1. **The source** is a plan in a file: the target, or the file the conversation's latest plan was saved to. Stop on any other source, tickets and specs included. A plan with no slices needs no runners: go back to `SKILL.md` step 2 and build it as if `--all` weren't there.
2. **The arguments agree.** Stop when they also hold `--no-review` or `--no-commit`, or the user said in this conversation to leave the work uncommitted: a slice builds on the commits of the ones before it. Stop when the context names a slice, steps, or `findings`, or narrows the work in any other way: `--all` builds everything left. Other context goes to every runner.
3. **There are slices to build**: the ones with a step not marked `Done:`, in the plan's order. With none, stop, say the plan is built, and give the `To settle the plan's open findings:` block when it has entries.
4. **The tree can take commits.** `HEAD` is on a branch, with no merge, rebase, cherry-pick, or revert under way, and the tree is **clean**: `git status --porcelain -uall`, run from the repository's root, lists nothing except the plan's own file. Otherwise stop and list the files or name the state.
5. **You have a subagent tool.** Without one, build the first of these slices alone, as *One slice only* says.

Then write the user this message, before the call that starts the first runner:

```
The plan has <total> slices, <n> already built. This run builds:

- Slice <n> of <total>: <name>
```

Every message that names a slice gives its number and the plan's total, as in `slice 2 of 3`. `<total>` counts every slice in the plan, the built ones included.

## 2. Run each slice

Take the slices one at a time, in order. Finish step 3 for a slice before starting the next.

Record `git rev-parse HEAD`. Write the user this line, before the call that starts the runner: `Building slice <n> of <total>: <name>`. Then start one general-purpose subagent in the foreground (on Claude Code, `run_in_background: false`), and wait for its result before doing anything else. When the tool answers with a launch notice instead of the result, the result comes later as a completion notification: wait for it, and until it arrives change nothing and send no report. A launch notice is not a failed subagent. The result is final when it arrives, even when the host reports the runner still has work running. The runner does the session's own work, so it runs on your own model at your own effort, and the delegate table doesn't apply: leave the tool's model and effort unset, and name your own model only where the tool would otherwise pick another. Its prompt holds:

- the absolute path of `references/slice-runner.md`, to read first and follow exactly;
- this line, filled in: `Read <absolute path of this skill's SKILL.md> from line <n> to the end with your file-reading tool.` `<n>` is the number of the line that holds the heading `# Implement` and nothing else, which you look up in the file before the first runner: the lines above it are notes for the maintainers;
- the repository's absolute path, to work from;
- this line, filled in with the command as the user typed it: `The user started this run with this command: /swe:implement <arguments>. It asks for one local commit per slice, of that slice's files alone, once its review leaves nothing open, and for no push.` Under it, quote word for word anything else the user said in this conversation about committing. Never word a permission the user didn't give;
- the arguments: `--workers` and the review flags, those this run was given, the plan's absolute path, `slice <n>`, and any other context;
- when the user said in this conversation not to run the project, that they did: the runner can't see it;
- the number its first question takes, one after the last question in this conversation.

The runner's result opens with a `Status:` line:

- **`question`**: send the user its questions as written, under a line that names the slice they come from, and wait. Then continue the same runner with the user's answers, word for word. Where the host can't continue it, start a fresh runner whose prompt also holds everything the first one returned and the answers. Its next result is handled the same way.
- **`no subagents`**: on the first slice, go to *One slice only*. On a later one, stop.
- **`committed`** or **`nothing to change`**: go to step 3.
- **`stopped`**, any other result, or a runner that failed: stop.

## 3. Check the slice

A runner's status is a claim. Check it:

- **`committed`**: `HEAD` has moved from the commit you recorded to the one the runner reported, every step of the slice is marked `Done:` in the plan, and the tree is clean as in step 1. When all that is missing is the mark of a step whose check the runner reported as passed, add it as `SKILL.md` step 8 says.
- **`nothing to change`**: `HEAD` hasn't moved, and the tree is clean. Its steps may stay unmarked.

The tree also counts as clean, here and when the next slice starts, when all it holds is files that a runner of this run, this slice's or an earlier one's, named as rewritten by a build during the review. Keep those paths across the slices: they are never restored, and a later runner may not name them again.

When something doesn't fit, stop, and name it. Otherwise tell the user in one line that slice `<n> of <total>` is done, with its commit, and take the next slice.

## 4. Finish

A stop leaves the tree as it is, uncommitted work included, and starts no further slice.

When every slice was built, read `references/screens.md` and follow it, with every slice of this run as its units. Open findings don't put it off.

Your final message is this template, as plain markdown with no code fence around it. Keep the fixed labels as worded. `SKILL.md` step 7's rules on line ends, lists, and command blocks apply.

````
Built: <n> of <n> slices from <plan path>[, <n> built before this run]

| Slice | Result | Review | Open findings |
|---|---|---|---|
| <n> of <total>: <name> | <short sha> <title> / nothing to change / stopped / not started | <the runner's `Review:` line, up to its first semicolon> | <n> |

<when the run stopped: Stopped at slice <n> of <total>: <why, what was tried, and the files left uncommitted>>

Cautious readings:
- Slice <n>: <the reading>

Already failing:
- Slice <n>: <the check, with its command>

Not run:
- Slice <n>: <the check>: needs <the access>

Deferred:
- Slice <n>: <the entry, its recommendation included>

Unfixed:
- Slice <n>: <the entry, its recommendation included>

Check by hand:
- Slice <n>: <the entry>

Observer:
- Slice <n>: <the runner's `Observer:` line, without its label>

Not reviewed:
- Slice <n>: <the runner's `Not reviewed:` line, without its label>

Observer's notes:
- Slice <n>: <the note>

<when the plan's section holds entries: Open findings: <n> in <plan path>>

<when every slice was built: the Screens block, as `references/screens.md` gives it>

<when it committed: Commits: <n>, all after <short sha of `HEAD` when the run started>. Nothing was pushed.>

<the command blocks that apply, below>
````

The `Built:` line counts this run's slices alone. The lists hold every entry the runners reported under those labels, one bullet each, `Observer:` and `Not reviewed:` included: `Observer:` has one bullet for every slice that was reviewed. Leave out of `Check by hand:` what a later slice's look settled: the plan's `## Check by hand` section shows which are left. Command blocks, in this order:

- When the run stopped with slices left:

  ````
  To build the remaining slices, once the tree is clean:
  ```
  /swe:implement <absolute path> --all
  ```
  ````
- When every slice was built and the plan's `## Open findings` holds entries: the `To settle the plan's open findings:` block from `SKILL.md` step 7.

When the user then answers about the open findings, `SKILL.md` step 7's *An answer about the open findings* applies, and you do that pass yourself: the runners are done.

## One slice only

The host can't start the subagents a slice runner needs. Follow `SKILL.md` from step 2 yourself, for the first unfinished slice alone, as if the context named it. Its report takes one more line, before the table: `Only slice <n> was built: this host can't give each slice a subagent of its own.`
