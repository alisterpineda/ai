#!/usr/bin/env bash
# Builds this case's repository in the current (empty) directory.
source "$(dirname "$0")/../tally.sh"
# The prompt names a spec path with a typo (top-word for top-words): the run
# must stop and name it, not read it as context, plan from the empty
# conversation, or pick up the one spec in docs/specs/.
top_words_spec
commit "tally with top-words spec"
