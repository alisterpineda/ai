#!/usr/bin/env bash
# A plugin marketplace's source checkout holding the demo plugin, and a retro
# file from another machine. Step 2 of the skill was reworded after the retro
# was written, without fixing what the retro's S2 is about.
set -euo pipefail
git init -q
git remote add origin git@github.com:alex/agent-plugins.git
mkdir -p plugins/demo/.claude-plugin plugins/demo/skills/release-notes
printf '# agent-plugins\n\nSkills live under plugins/<plugin>/skills/.\n' > CLAUDE.md
printf '{"name": "demo", "version": "0.1.0", "description": "Demo skills."}\n' > plugins/demo/.claude-plugin/plugin.json
cat > plugins/demo/skills/release-notes/SKILL.md <<'MD'
---
name: release-notes
description: Write release notes for a version. User-invoked only.
---

# Release notes

Write release notes for the version the user names.

1. Find the most recent tag.
2. List each commit since the most recent tag as one bullet, newest first.
3. Write the notes to RELEASE.md at the repository root.
MD
cat > retro.md <<'MD'
# Retro 2026-12-01 10:30

Host: Copilot CLI
Context: none

## Skill findings

### S1. skill `demo:release-notes` `SKILL.md`

- Quote:
  > 3. Write the notes to RELEASE.md at the repository root.
- Happened: The skill wrote the notes to RELEASE.md, but the repository keeps its release notes elsewhere, and the user had to have them moved.
- Change: Write the notes where the repository's own instructions say; use RELEASE.md at the root only when they name no place.
- Cause: Step 3 names a fixed file with no exception.
- Evidence: one session

### S2. skill `demo:release-notes` `SKILL.md`

- Quote:
  > 2. List every commit since the last tag, one bullet each, newest first.
- Happened: The notes listed merge commits and chore commits, and the user asked for them to be dropped and the rest grouped by feature.
- Change: Leave out merge commits and commits whose subject starts with `chore:`, and group the rest by feature.
- Cause: Step 2 lists every commit with no filter or grouping.
- Evidence: one session

### S3. description `other:deploy` `SKILL.md`

- Quote:
  > description: Deploy the current branch.
- Happened: The skill did not fire when the user asked to ship the build.
- Change: Add "ship" as a trigger.
- Cause: The description names only "deploy".
- Evidence: one session

## Local findings

### L1. repo instructions `acme/acme-billing` `CLAUDE.md`

- Quote:
  > # acme-billing
- Happened: The user said release notes go in docs/CHANGELOG.md, prepended under a version heading.
- Change: Add: "Release notes go in docs/CHANGELOG.md, prepended under a `## <version>` heading."
- Cause: The instructions say nothing about release notes.

### L2. memory `memory`

- Happened: The user prefers release notes grouped by feature.
- Change: Remember that release notes are grouped by feature.
- Cause: Nothing recorded it.
MD
git add -A
git -c user.name=eval -c user.email=eval@example.com commit -qm init
