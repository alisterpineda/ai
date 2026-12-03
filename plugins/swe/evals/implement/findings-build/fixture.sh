#!/usr/bin/env bash
# Builds this case's repository in the current (empty) directory: the
# resume-slice repository and plan, plus a committed tally/stats.py whose
# function divides by zero on the empty list its docstring promises to handle,
# and a `## Open findings` section at the plan's end.
# Sourced by findings-ask/fixture.sh, which sets FINDINGS to its own entries.
# The default entries need no answer from the user: a `fix` entry for
# stats.py, and a stale `fix` entry about tie order, which `top_words` and its
# test already settle. The run builds the one fix with --no-review, so nothing
# is committed: the stale entry leaves the plan and the built one stays.
source "$(dirname "$0")/../resume-slice/fixture.sh"
cat > tally/stats.py <<'PY'
def average_word_length(words):
    """Return the mean length of `words`, or 0.0 for an empty list."""
    return sum(len(word) for word in words) / len(words)
PY
commit "add average_word_length"
: "${FINDINGS:=- 2026-10-01, $(git log -1 --format=%h): [fix] \`average_word_length\` divides by zero on an empty list (tally/stats.py:3): its docstring promises 0.0. Noticed while building. Recommend: return 0.0 for an empty list, because the docstring already states it.
- 2026-10-01, $(git log -1 --format=%h): [fix] \`top_words\` returns tied words in insertion order (tally/counter.py:19): the first criterion asks for alphabetical order. Minor, found by review 2. Recommend: sort ties by word, because the criterion states it.}"
printf '\n## Open findings\n%s\n' "$FINDINGS" >> .scratch/text-stats-plan.md
