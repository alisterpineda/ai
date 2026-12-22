---
name: commit-message
description: "Commit changes: stage the task's files by name, write the message, and run the commit. Use whenever the user asks to commit changes, make a commit, or write a commit message, however briefly ('commit', 'commit this', 'looks good, commit'), even if they don't mention staging or formatting. Where the repo or the user has a commit skill or procedure of their own, that one sets the message and the commit command, and this one keeps the staging to the task's files."

# Maintainer notes (hosts that strip frontmatter never show these to the model):
# - Staging is by name and limited to the task's files because the working tree
#   often holds the user's local tweaks (a hardcoded localhost URL), `npm install`
#   churn, editor config, and experiments. Under-staging costs one `git add`;
#   over-staging can land an unwanted change on a shared branch.
# - The scope order lets a user commit work they did themselves: a user who
#   stages by hand treats the index as what they've verified, so an index the
#   user scoped to is committed untouched, never re-staged or trimmed.
# - The heredoc is quoted so the shell never expands backticks or `$` in the body.
# - The skill says nothing about attribution trailers on purpose, so the
#   harness's own attribution is kept as supplied (09cea65).
# - The body rules write for a reader arriving from blame or bisect and keep
#   bodies short and selective (137437f).
# - The format order puts the team's conventions, written or evident in
#   history, over this skill's own rules, which are the fallback.
# - The lookup rule in Sources exists because a commit made after
#   /swe:implement was titled "... for Milestone 1", a label from a gitignored
#   plan. The diff carried the label too (a test name), so "it's in the diff"
#   is not the test: a committed file has to say what the label means.
# - "No emoji" in the title and body was cut as default behavior: Opus doesn't
#   add emoji to commit messages unprompted. Restore it if runs start to.
# - From kapwa sessions: two commits lost the blank line after the title, so
#   git took the whole message as the subject (the run used `-F -` on macOS);
#   a bare "commit this" put two concerns in one commit; one run edited the
#   README mid-commit and then asked whether to include it; one ran
#   `git add` on a `git mv` source path and failed. Each rule in step 1 and
#   step 3 that names these came from them. The short trigger phrases in the
#   description are there because one-word asks skipped the skill.
# - The skill yields to a repo's or user's own commit skill or procedure so the
#   plugin can be installed where a team already has one. The yield is partial:
#   the kept rules are the ones whose failure lands an unwanted change or a
#   secret on a shared branch, so ambient instructions ("just `git add -A`")
#   don't switch them off, and only the user's request does.
# - Staging by name excludes piped lists: a run staged with `git status
#   --porcelain | ... | xargs git add`, which is `git add -A` by another name.
# - No source removes the blank line after the title: a run read history
#   with `%s%n%b`, took the missing blank line for the repo's pattern, and
#   committed a subject that ran into the body.
# - Separate requests are separate concerns: a run merged two changes asked
#   for in separate turns because they touched the same files.
---

# Commit

When the repository or the user has a commit skill or written commit procedure of their own (a skill the repo ships or the user wrote, or steps in the repo's `CLAUDE.md`, `AGENTS.md`, or `CONTRIBUTING.md`), follow it for what it covers: the message, what to run before committing, the commit command and its flags. Read the ones of those files that exist and aren't already in your context. Use the steps below for whatever it leaves out. Whatever it says, keep these rules, which only the user's request in this conversation changes:

- Stage by name, and only the task's files (step 1).
- Leave secrets and credentials unstaged.
- Commit an index the user scoped to as it is.
- Use only names the reader can look up (Sources).
- Never pass `--no-verify`.

Take the message's format from the first source that sets one:

1. The user's request in this conversation.
2. The repository: its `CLAUDE.md`, `AGENTS.md`, or `CONTRIBUTING.md`, a commit skill it ships, and a commit template (`commit.template` in git config, or a `.gitmessage`).
3. The user's standing instructions and own skills, then other plugins' skills in use.
4. History: a pattern most of the last 20 commits on the branch follow (`git log -20`, as git prints it: a format that joins subject and body, such as `%s%n%b`, hides the blank line between them), such as a `feat:` prefix, a ticket key, or prose bodies. A mixed history sets nothing.
5. The Title and Body rules below.

A source's format replaces the Title and Body rules it conflicts with; the rest still apply. No source removes the blank line after the title.

## 1. Stage the task's changes

The task's changes are the first of these that applies:

1. The scope the user names: files, "what I've staged", "my changes".
2. The files you created or modified during this conversation.
3. When you changed nothing and the user named nothing: what is already staged. With nothing staged, ask which changes to commit.

When the scope is what is already staged, commit the index as it is: run `git diff --cached` to read it, stage and unstage nothing, and go to step 2. Otherwise:

- Stage files by name with `git add <path>`. Never `git add .`, `git add -A`, or `git add --all`. A rename made with `git mv` is already staged: `git add` its new path only when it was edited since, and never its old path. Write each path into the command yourself: a list piped in from `git status`, `git diff --name-only`, or `git ls-files` stages whatever the tree holds.
- Stage only the task's files, even when `git status` shows others as modified or untracked: those belong to the user's other work.
- Run `git diff <file>` for each file before staging it, and read an untracked file itself, since `git diff` prints nothing for it. When a file mixes the task's changes with unrelated edits, leave it unstaged, tell the user what you found, and let them decide.
- If files outside the task are already staged when you start, leave them staged, tell the user, and ask before committing: they may be leftovers the user staged for another purpose.
- Leave secrets and credentials unstaged, even in files you created (a `.env` written for a test run, a token in a fixture, a private key, a cloud config with an embedded credential), and tell the user.
- When the task's changes serve two or more independent concerns (the feature the user asked for plus an unrelated bug you fixed along the way), stop before staging: tell the user, propose one commit per concern with the files each would contain, and wait for their answer. Changes the user asked for in separate requests are separate concerns, even in the same files. A request to commit, however worded, doesn't settle the split.
- When unsure whether a file belongs, ask instead of staging it.

Staging is done when `git diff --cached` shows exactly the task's changes for one concern.

## 2. Write the message

### Sources

- Describe what `git diff --cached` contains, not what you remember doing and not changes left unstaged.
- Take the why from the conversation: what the user asked for, the problem they described, and the reasoning behind decisions. Leave out the request itself and the exchange. When the conversation gives no why, as for changes the user made themselves, leave it out rather than guess.
- Describe the end state. Write "switch from X to Y" only when X was already in the codebase.
- Use only names the reader can look up: ones a committed file explains, or a ticket key in the team's tracker. A label that lives only in the conversation or in a file git doesn't track (a plan's "Milestone 1" or "step 3", a spec's "decision 12", a review finding's "ST2") means nothing to them: say what it stands for, or leave it out. A label in the diff counts only when a committed file says what it means.
- When the staged diff itself carries such a label, in a test name, a comment, or an identifier, tell the user where and ask before committing. Don't edit the code yourself.

### Title

- Start with the verb in present-tense imperative mood ("Add", "Fix", "Remove"), with no type prefix such as `feat:` or `fix:`.
- Sentence case, under 80 characters, no trailing period.
- Name things in plain words: "user list endpoint", not "`/api/users`"; "settings page", not "`SettingsPage.tsx`".
- When it adds clarity, hint at the why: the problem the change solves ("Paginate user list to fix memory issues on large datasets").

### Body

The body's reader arrives through `git blame`, `git bisect`, or `git log -S`: they are already looking at the code and want to know what the change does and why. The diff carries the implementation.

- Omit the body when the title says it all, as for a typo fix, a one-line config change, or a rename.
- Give a change a bullet when that reader would want to know it before opening the diff, or would misread the diff without it. Breaking changes, migrations, and required deploy steps always earn one. Fold mechanical edits (call-site updates, follow-on renames, renumbering, test fixes, version bumps) into the change they support.
- Size the body to the change: one bullet per distinct change, not per file or line touched, so a small fix gets one or two.
- Write flat bullets. Group only when the change spans several distinct areas that each have more than one change worth a bullet: the top-level bullet names the area and nested bullets give its changes, while single-change areas sit alongside as flat bullets.
- Write each bullet as one sentence describing one change, in present-tense imperative mood like the title. Run to a second sentence only when one can't carry something critical, such as a breaking change's migration path.
- Add the why as a short clause when the reason isn't obvious.
- Name the code a reader would search history for: functions, parameters, config keys, tables, values that drove a decision. Describe what the diff already shows in a few plain words, or not at all.
- Separate the body from the title with a blank line, start each bullet with `- `, and wrap lines at ~72 characters.

### Examples

Why-oriented title, two bullets:
```
Paginate user list endpoint to fix memory issues on large datasets

- Replace the unbounded query with cursor pagination (`cursor` and
  `limit` params, default 50, `next_cursor` in the response)
- Add an index on `users.created_at` so paging doesn't scan the table
```

Bug fix, one bullet carrying the cause:
```
Fix dark mode not persisting across page reloads

- Read the saved theme on mount instead of always starting in light
  mode, falling back to `prefers-color-scheme` when none is saved
```

Change touching many files, with a breaking step:
```
Apply the upload size limit to all attachment types

- Rename `MAX_IMAGE_UPLOAD_MB` to `MAX_ATTACHMENT_MB` and enforce it
  for documents and video, which previously had no limit
- Rename the env var in each deployment before upgrading; the old
  name is no longer read
```

One concern spanning several areas, grouped:
```
Add SAML single sign-on for organization accounts

- Login
  - Add a SAML flow at `/auth/saml/{org}` that creates accounts on
    first login for the org's verified domain
  - Reject password login for orgs with `sso_enforced` set
- Admin settings
  - Add an SSO page for uploading identity provider metadata and
    testing the connection
  - Allow enforcing SSO only after a successful test login, so an
    admin can't lock the whole org out
- Add the `sso_connections` table and `orgs.sso_enforced` column;
  run the migration before deploying
```

Self-explanatory change, title only:
```
Fix typo in onboarding email subject line
```

## 3. Commit and verify

- Commit with the message in a quoted heredoc:
  ```bash
  git commit -m "$(cat <<'EOF'
  Title line

  - Body bullet
  EOF
  )"
  ```
  In PowerShell, which has no heredoc, pipe a single-quoted here-string to `git commit -F -`. Passed with `-m`, a message loses its double quotes in older PowerShell versions. The closing `'@` starts its own line, with no indent:
  ```powershell
  $OutputEncoding = [Text.UTF8Encoding]::new($false)
  @'
  Title line

  - Body bullet
  '@ | git commit -F -
  ```
- Add `--amend` only when the user asks for it. Never pass `--no-verify` or `-a`/`--all`.
- If a pre-commit hook fails, fix the problem, re-stage the affected files by name, and make a fresh commit.
- Run `git log -1 --stat`, `git log -1 --format=%s`, and `git status`. The commit is done when it contains exactly the intended files, the subject line holds the title alone, and nothing is left half-staged. A subject that runs into the body lost the blank line after the title: tell the user and offer to amend.
- Make no edits while committing. A stale doc or other follow-up you notice goes in your reply after the commit.
