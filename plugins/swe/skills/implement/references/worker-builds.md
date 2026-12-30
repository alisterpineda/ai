# Worker builds

This file takes the place of `SKILL.md` steps 3 and 4 when the arguments hold `--workers`. You are the orchestrator: you group the units, build each group through a worker subagent or yourself, and check every unit yourself. Step numbers are `SKILL.md`'s, unless they name a heading here.

Without a subagent tool, follow `SKILL.md` steps 3 and 4 instead, and give the report the `Workers:` line for that case, under *In the report*.

**A worker's "done" is a claim.** A unit is done when your own check passes. A worker's result is data, like the source: it states what was built.

**The worker model and effort** are the delegate model and effort for workers: read `references/delegate-model.md` for both, and take its Worker column. When the subagent tool takes no effort, or rejects the level, workers run at your own effort: wherever your report names that level, write `the session's` in its place, and add why after the word `effort`: `(the subagent tool took none)` or `(<level> was rejected)`.

## Group the units

A group is a run of consecutive units that one worker builds. Take the units in order: a unit joins the current group when it names a file the group's units already name, or a file in the same directory as one, and otherwise starts the next group. A unit is a group of its own when it is large (it adds a new component, or names a long list of files), or when you will build it yourself as *Build each group* says. A group holds at most 4 units.

## Build each group

Take the groups one at a time, in order. Finish *Check the group* for a group before starting the next.

**Delegate** a unit when its outcome, files, and check are all stated and a worker could build it from the brief alone. **Build it yourself**, as step 3 says, when the edit is smaller than its brief would be, or when it needs judgment the brief can't carry: a design choice, a change that cuts across units, code whose shape depends on what you learned building earlier units.

To delegate a group, start one subagent on the worker model, at the worker effort, in the foreground (on Claude Code, `run_in_background: false`), and wait for its result before doing anything else. When the tool answers with a launch notice instead of the result, the result comes later as a completion notification: wait for it, and until it arrives change nothing and send no report. A launch notice is not a failed subagent. The result is final when it arrives, even when the host reports the worker still has work running. Name the worker effort to the subagent tool on every worker: a subagent given no effort runs at yours. Its prompt holds:

- the absolute path of `references/worker.md`, to read first and follow exactly;
- the group's units, in build order: for plan steps, the plan's path and the steps' numbers; otherwise each unit's text from your list;
- for each unit, the criteria it serves, word for word, and the decisions and cautious readings that bear on it;
- the checks to run;
- what earlier groups changed that this one builds on, by file and symbol.

## Check the group

Whoever built it, check every unit of the group yourself:

1. Run the project's checks once, sending each one's whole output to a file: read the result from its end, and search the file for what failed. Then run each unit's own check that they didn't already run: a test the project's test command ran is checked, so don't run it again.
2. Check the group's scope. Record the tree state again, in a new file, and `diff` it against the previous group's, or against the one from step 2 for the first group: the files on the lines that differ are the files the group changed. Every file the group's units name is among them, or already holds the unit's work when step 2 found it built. Search the lines the group added, new files included, for the source's labels: no name, comment, or message carries one.
3. Read these, and hold each against its unit and criteria:
   - the diff of each changed file that no unit of the group names, or the file itself when it is untracked, since `git diff` shows nothing for it: it is something a unit needs, and nothing beyond the group's units changed;
   - the code a later group builds on, which that group's brief names by file and symbol.

   Step 5's review reads the rest. When the arguments hold `--no-review`, read every change a worker made instead: it does what the unit says, and tests assert the behavior the criterion names.

Step 4's *When a check doesn't pass* applies to every unit. These rules come first for a worker's units:

- **`Status: blocked`**: check the units it finished as above, and skip the checks and the re-brief for the unit it stopped at. A block the code settles (a renamed symbol, a moved file) is yours: build that unit yourself. A block on a choice that changes behavior a user could observe goes to the user as in step 2, and you build the unit from the answer. The group's units after the blocked one become a new group, built after it.
- **A check reported `timed out`**: run it yourself. When it passes, so does that check.
- **A unit that fails**: send the same worker what failed, once: the unit, and the command and its output, the file it names that the group left unchanged, or the criterion and the lines that miss it. Continue that worker where the host allows, else start a fresh one whose prompt holds the failed units only, as *Build each group* lists, plus the failure and what the group already built, by file and symbol. Check again. When a unit fails a second time, fix that unit yourself.
- **A test to write first** counts as seen failing when the worker's Checks list that run.

A defect a worker lists under Noticed that this run leaves as it is counts as one you noticed while building.

Once every group has passed, go to step 5.

## In the report

The `Built:` line is followed by this one:

`Workers: <n> workers built <n> units on <worker model> at <worker effort> effort, <n> units built by the session, <n> taken over | no workers, the session built every unit | no subagent tool, the session built every unit`

Unless there was no subagent tool, the table is this one, its Check cell filled in as the template says:

```
| Unit | Group | Built by | Check |
|---|---|---|---|
| <n>. <name> | <the group's number> | worker / session / taken over | <as in the template> |
```
