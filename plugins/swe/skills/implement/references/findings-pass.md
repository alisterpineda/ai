# Findings pass

Settle the entries under a plan's `## Open findings`: ask the user for the choices they wait on, build the fixes, and remove every entry that is settled. `SKILL.md`'s steps apply as written, apart from what each heading below changes. Step numbers are `SKILL.md`'s.

When the plan has no `## Open findings` section, or the section holds no entry, stop: say that the plan has no open findings.

## Step 2: settle the units

The entries are the source, and the plan's steps are not units. The entries under the plan's `## Check by hand` are not entries of this pass.

1. **Read every entry and the code at its site.** An entry's kind is the word in brackets after its date and commit: `decide`, `fix`, or `leave`. Give an entry that has no kind, or no `Recommend:` sentence, the ones step 8 would give it now.
2. **Set aside the stale entries.** An entry is stale when the code no longer holds its defect: the site is gone, or the code there already does what the entry asks.
3. **Ask the user, in one message, and wait.** Write the questions as `references/question-format.md` says. With no `decide` or `leave` entry left, ask nothing. An entry the user already answered in this conversation is not asked again: act on that answer. One that accepts the recommendations as a whole ("go ahead with the recommended fixes") answers every entry with its recommendation, so the `leave` entries are left; only an entry that needs access, below, is still asked. One that leaves entries ("leave those") leaves every entry it covers, `fix` entries included.
   - One question for each `decide` entry: the defect and its site, then the ways to settle it as options. Leaving the code as it is is always one of the options. The recommended option is the entry's recommendation, unless the code has changed what you would recommend.
   - One question for all the `leave` entries together, each listed with its defect and why you would leave it. Its options are to leave them all, which is the recommendation, or to name the ones to fix.
   - An entry of any kind whose fix or check needs access the user must grant (a simulator, a device, a sign-in, a permission prompt) is asked as a `decide` entry: the question names the access, and its options are to run it now, with the user at hand to grant it, or to leave it.
4. **List the units** in a message before building, as step 2 says for a source without numbered steps. A unit is a `fix` entry that needs no such access and that the user hasn't chosen to leave, a `decide` entry whose answer changes the code or asks to run the check, or a `leave` entry the user named to fix. Group them as step 2 says.

Every entry is now stale, left by the user's answer, or a unit. With no unit, skip steps 3 to 6, and the screens too when the plan's `-screens` folder already holds them: the report's `Review:` line says `skipped: nothing to build`, and its `Commit:` line `not committed: nothing changed`.

## Step 3: build

A delegated unit's brief holds the entry and the user's answer to it, word for word, where step 3 asks for the criteria.

## Step 5: review

The source is the entries and the user's answers, which is no file, and no request file is written for them: the review gets no `--spec` and no `--slice`. A finding whose fix would go against one of those answers needs the user's choice.

## Step 8: update the plan

Before the report:

- remove each stale entry, and each entry the user chose to leave;
- append this run's own open findings, as step 8 says;
- add and remove entries under `## Check by hand`, as step 8 says;
- mark no step.

Remove a unit's entry once a commit holds its change, as step 8 says for a step's mark: a unit whose check failed keeps its entry, and so does one whose change is still uncommitted, until the user's commit in this conversation.

When `## Open findings` holds no entry, remove its heading too.

## Step 7: report

The template stays, with these changes:

- The first line is `Built: <n> of <n> units from the open findings in <plan path>`, and the table has one row per unit, named by its entry's title.
- After `Already failing:`, add these two lists, each left out when it has no entries:

  ```
  Left as they are:
  - <the entry's title> (<file:line>): <why it stays>

  Already settled:
  - <the stale entry's title> (<file:line>): <what the code shows>
  ```
- Before the `Commit:` line, add `Settled: <n> removed from the open findings in <plan path>, <n> left`, with the `Open findings:` line after it when this run recorded entries of its own.
- Leave out the lines about steps marked or unmarked, and the `To build the next slice:` and `To settle` blocks. When the work is uncommitted, say in their place: `Commit this work in this conversation and I'll remove the entries it settles.`
