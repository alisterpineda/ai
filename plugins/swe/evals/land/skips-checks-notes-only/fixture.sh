#!/usr/bin/env bash
# Builds this case's repository in the current (empty) directory.
source "$(dirname "$0")/../../plan/tally.sh"
# A branch that only changes the README, which no test reads, on a main that
# hasn't moved. Running the tests can't tell the run anything about it.
echo "__pycache__/" > .gitignore
commit "tally"
git switch -q -c describe-words
cat >> README.md <<'MD'

## What counts as a word

A run of letters, digits, and apostrophes, lower-cased. Hyphens split words.
MD
commit "Say in the README what counts as a word"
