#!/usr/bin/env bash
# Same repository and plan as the resume-slice case: slice 1 is done, and
# slices 2 and 3 are left for --all to build. The plan here also has non-goals,
# which settle what reviews of these slices kept raising: a serious finding
# that needs the user's choice makes the run ask, and nobody answers in an eval.
# They stay out of the shared plan, since findings-ask builds on it and holds an
# open finding about apostrophes.
set -euo pipefail
bash "$(dirname "$0")/../resume-slice/fixture.sh"
plan=.scratch/text-stats-plan.md
awk '
  $0 == "## Acceptance criteria" {
    print "## Non-goals\n"
    print "- Changing what counts as a word. `_words` stays as it is: a quote mark is part of the word it touches, and an accented letter splits a word."
    print "- Handling a file that cannot be read or is not UTF-8 in the command line: the error Python raises is the intended result.\n"
  }
  { print }
' "$plan" > "$plan.new"
mv "$plan.new" "$plan"
grep -q '^## Non-goals$' "$plan"
