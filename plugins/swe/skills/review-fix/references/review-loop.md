# Review loop

Review the work, fix the findings that need no choice from the user, and review again, at most 7 reviews. The review only reports; you make the fixes.

The skill that sent you here named **the work** (the files whose findings are yours to fix), **the source** (what states what the work should do, which may be nothing), and the **starting changes**, and set the review model and the review effort.

## Run a review

Start one general-purpose subagent on the review model, at the review effort, in the foreground (on Claude Code, `run_in_background: false`), and wait for its result before doing anything else. When the tool answers with a launch notice instead of the result, the result comes later as a completion notification: wait for it, and until it arrives change nothing and send no report. A launch notice is not a failed subagent. Its prompt holds:

- the repository's absolute path, to work from;
- to invoke the skill `swe:code-review-core`, by name, and follow it to the end, with these arguments and no target: `--uncommitted`, then `--spec <the source's absolute path>` when the source is a file, then `--slice <n>` when the work is one slice of the source, `--model <name>` when the arguments held `--review-model`, `--effort <the review effort>`, and `--serious-only` on the second review and every later one;
- that its final message is the review's report, or the message that stopped the review, word for word.

Without a subagent tool, invoke `swe:code-review-core` yourself, by name, with the same arguments. When it hands its report back, continue here.

The result is one of:

- **A report** (it starts `# Code review:`): go to *After each review*.
- **`nothing to review`** that names no file left out or not captured: the loop ends, with nothing to fix.
- **Anything else**, a `nothing to review` that names such files included, or the skill can't be reached: the loop ends, and what came back is the reason this review did not report. On the first review, no review ran. On a later one, the earlier reviews and their fixes still go in the report.

## The ledger

Keep one entry per confirmed finding across the reviews: its title, its site, its root cause, and what you did with it. A finding in a later review is the **same finding** as an entry when it names the same root cause at the same site, whatever its ID, wording, or line number.

A finding can hold more than one claim: the review merges claims at one site, so a scope-creep finding may also name a defect in the code it calls unrequested, and other sections then point to it with `See <ID>`. Give each claim its own entry and take each through the rules below on its own. The finding's suggested fix answers only one of them.

A finding is **serious** when the review rates it `MAJOR` or `CRITICAL`, or when the first review gives its kind as an unmet criterion, and **minor** otherwise. From the second review on, an unmet criterion rated `MINOR` is minor. A finding seen again is judged as the latest review rates it.

## After each review

Take each confirmed finding in the report's order and do the first of these that applies:

1. **The same finding as one you deferred or left unfixed, or one the user chose to leave**: its entry stays as it is.
2. **The same finding as one you fixed**: the fix didn't hold. Leave the code as it is, and mark the entry unfixed when the finding is serious, noted when it is minor.
3. **This is the last review the limit allows, and the finding is serious**: mark it unfixed, as found by the last review. A fix made now would reach the tree unreviewed.
4. **Its site is in a file from the starting changes that is outside the work**: defer it as in the tree before this run, or, for a documentation finding the work caused, as in a file that already held the user's own changes. The same goes for a file that a review of this run names as `Rewritten by a build:` and that the work didn't change: defer the finding as in a file that a build during the review rewrote. A file of the work is yours to fix as a whole, the lines that were there at the start included: a finding anywhere in it goes on to the next rule.
5. **This is the second review or a later one, and the finding is minor**: note it, with the review that found it, and leave the code as it is. A noted entry seen again as minor stays as it is.
6. **Its fix needs the user's choice**: defer it, with the choice in one sentence. A fix needs a choice when:
   - the ways to fix it differ in behavior a user could observe, and neither the source nor the code around it settles which;
   - it would add behavior a user could observe that the source doesn't state, such as a limit, a timeout, a fallback, or a changed name or output, even when that behavior closes the defect;
   - it would contradict a decision or criterion the source states;
   - it is new work the source doesn't describe, or work the source gives to a later slice or step;
   - it would remove code that was in the starting changes, or rewrite it beyond correcting the defect. Code the source doesn't ask for that was there at the start is the user's to keep or drop. A defect inside that code is a separate claim that this bullet doesn't defer: correcting it where it stands goes on through the other bullets, and to rule 7 when none applies.

   A serious finding that only the first two of these would defer is fixed instead, by the fix that adds the least such behavior.
7. **Otherwise fix it yourself**, whatever its severity. The finding's suggested fix is a starting point. Where the repo tests that area, the fix comes with a test that fails without it. A finding's ID is one of the source's labels and stays out of the repo.

A review from the second on also lists minor findings under `## Dropped unverified`, which no verifier checked. They are not confirmed findings and go through none of the rules above. Use the list for one thing: when an entry is the same finding as one you fixed, mark that ledger entry noted, as a fix that may not have held. It leads to no fix.

When this review led to no fix that is still in the tree, go to *Ask before the loop ends*. Otherwise run the checks for this round's fixes, then the next review. A failure your fixes caused is yours to fix; when a fix still fails the checks after three attempts, undo that fix and mark its finding unfixed.

**The checks for a round's fixes** are the project's checks narrowed to what the fixes changed: the build, typecheck, and lint, the test suite of each project or package a fix changed a file in, and any test the repo's instructions say reads files outside its own area. Leave out the suites of projects and packages no fix touched. They cover the round only when they run after its last edit: after a later edit, however small, such as removing an unused import, run the ones that cover it again.

## Ask before the loop ends

The loop is about to end. Ask the user about each deferred entry that was serious in any review of this run, that rule 6 deferred, and that the user hasn't answered yet in this run. With none, the loop ends.

Read `references/question-format.md` and write one question per such entry, all in one message, then wait. A question gives the defect and its site, then the ways to fix it as options, with leaving the code as it is always one of them. The recommended option is the entry's recommendation. When the finding shows that something you told the user earlier was wrong, such as what an option they chose would do, say so in the question and give the corrected options.

Then act on each answer:

- **Leave it**: mark the entry as left by the user. It stays in the report's `Deferred:` list, with the user's choice as its reason.
- **A fix**: make it as rule 7 says, with the answer settling the choice, and mark the entry fixed. When the limit allows no further review, leave the code as it is instead and mark the entry unfixed, with the answer as its recommendation.

When a fix from an answer is still in the tree, run the checks for the fixes the answers led to, then the next review. Otherwise the loop ends.

## Record for the report

Keep, for the steps that follow in your skill: how many reviews reported, how many findings each one confirmed, and how the loop ended, and each ledger entry with its state, the files a fix changed, and the reason it was deferred, noted, or left unfixed. Keep too the **rewritten files**: each path any review of this run names as `Rewritten by a build:`.

Give each entry that was deferred, noted, or left unfixed a **recommendation**: what you would do about it and why, in one sentence. For an entry that waits on a choice, it names the option you would take. Recommend leaving the code as it is when the defect needs conditions this project doesn't have, or when the fix costs more than the defect does, and then say what would make it worth fixing.

The loop ended, by the first of these that fits:

- **review <n> did not report: <why>**: a review after the first came back without a report.
- **clean**: the last review confirmed nothing.
- **stopped at the limit**: the last review the limit allows confirmed a finding.
- **nothing left to fix**: every finding the last review confirmed was deferred, noted, or left unfixed.

## The review block

When at least one review reported, your skill's report holds this block where its template names it. Keep the first line as worded, filling in the values; word the entries yourself.

````
Review: <n> reviews, <clean | nothing left to fix | stopped at the limit | review <n> did not report: <why>>; <n> findings fixed, <n> deferred, <n> unfixed
Review model: <review model>, <review effort> effort
Findings per review: <the number each review confirmed, in order, comma-separated>

Fixed:
- <title> (<files the fix changed>): <what changed>

Deferred:
- <title> (<file:line>): <the defect>. <the choice it waits on | It was in the tree before this run. | The file already held your own changes. | A build during the review rewrote it. | You chose to leave it.> Recommend: <the recommendation>

Noted:
- <title> (<file:line>): <the defect>. <Minor, found by review <n>. | The fix didn't hold. | The fix may not have held: review <n> found it again, unverified.> Recommend: <the recommendation>

Unfixed:
- <title> (<file:line>): <the defect>. <The fix didn't hold. | Its fix failed the checks and was undone. | Found by the last review.> Recommend: <the recommendation>
````

- End the `Review:` and `Review model:` lines with two spaces, markdown's hard line break: without it, a host that renders markdown joins the three lines into one paragraph.
- Each list is its label and then one bullet per entry, with a blank line before the label and after the last bullet: without it, a markdown host reads the next line as part of the bullet above. Leave out a list, label included, when it has no entries.
