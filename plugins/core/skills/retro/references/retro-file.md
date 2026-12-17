# Retro file

A retro file carries findings to a machine or session that never saw the conversation, so each finding stands on its own. Write it in this layout; leave out a section with nothing in it, except `## Skill findings`, which says `None.` when empty. Reading one, accept any layout that carries the same fields.

```markdown
# Retro <YYYY-MM-DD HH:MM>

Host: <the agent host, such as Claude Code, Copilot CLI, VS Code, Codex>
Context: <the user's context, or none>
Sessions: <the current conversation | <n> sessions since <date>, from <hosts>>

## Skill findings

### S<n>. <skill | description> `<plugin>:<skill>` `<path inside the skill>`

- Quote:
  > <the target's lines the finding is about, verbatim; for an addition, the heading it goes under>
- Happened: <the moment, in terms of the skill's steps and the agent's actions>
- Change: <the edit, specific enough to make without the conversation>
- Cause: <the sentence that caused it, or the gap>
- Evidence: <one session | the user says it recurs | <n> sessions | <n> retro files>

### N<n>. new skill `<plugin>`: <name>

- Job: <the recurring job no skill covers>
- Trigger: <when it should fire>
- Evidence: <the user says it recurs | <n> sessions | <n> retro files | one session, held in the backlog>

## Backlog

- <check>: <what it catches, where it would run>

## Rejected

- <finding>: <reason>

## Local findings

### L<n>. <repo instructions | memory> `<repo>` `<path>`

- Quote:
  > <the target's lines, verbatim; for an addition, the heading it goes under>
- Happened: <the moment, with the detail the fix needs>
- Change: <the edit>
- Cause: <the sentence that caused it, or the gap>
```

- `## Local findings` comes last, so it can be cut in one piece.
- A memory finding's target is `memory`, with no repo or path.
- Number each prefix from 1, in the order the list in step 3 gave.
