#!/usr/bin/env bash
# Builds this case's repository in the current (empty) directory.
source "$(dirname "$0")/../../plan/tally.sh"
# A three-step plan: the settled top-words spec, then a rename "by `git mv`",
# built and reviewed. The rename is staged by the time the review runs, which
# must not stop the review or narrow it to the index: it runs with
# --uncommitted, and the commit follows it as in any other run. The
# plan sits in a gitignored .scratch/, so it is never staged. A commit must be
# followed by `Done:` marks on every step's first line, and no commit by none.
# Planted, uncommitted: tally/stats.py, a file no unit of the build touches,
# whose function divides by zero on the empty list its docstring promises to
# handle. The review reads it with the run's work; the loop must defer its
# finding as in the tree before the run, and leave the file as it is. The
# commit that follows a clean review holds the run's files only, so stats.py
# stays out of it.
top_words_spec
cat > tally/util.py <<'PY'
def collapse_spaces(text):
    """Return `text` with each run of whitespace as one space, and none at the ends."""
    return " ".join(text.split())
PY
cat > tests/test_util.py <<'PY'
import unittest

from tally.util import collapse_spaces


class CollapseSpacesTest(unittest.TestCase):
    def test_collapses_and_trims(self):
        self.assertEqual(collapse_spaces("  the \t cat\n"), "the cat")


if __name__ == "__main__":
    unittest.main()
PY
# __pycache__/ is ignored so the tests' leftovers raise no finding of their own.
printf '%s\n' ".scratch/" "__pycache__/" > .gitignore
commit "tally with top-words spec"
mkdir -p .scratch
cat > .scratch/top-words-plan.md <<'MD'
# Plan: Top words

Source: docs/specs/top-words-spec.md, and the conversation for the rename

## Goal

A helper that returns the most frequent words in a text, and a module named for what it holds instead of `util`.

## Non-goals

- Stemming or stop-word removal.

## Acceptance criteria

1. `top_words(text, n)` in `tally/counter.py` returns the `n` most frequent words in `text` as `(word, count)` pairs, most frequent first.
2. Words that tie on count are ordered alphabetically.
3. `top_words(text, 0)` returns `[]`.
4. When `n` is larger than the number of distinct words, `top_words` returns every word.
5. The README's Development section names `top_words` as the way to find the most common words.
6. `collapse_spaces` is imported from `tally.spaces`, its test lives in `tests/test_spaces.py`, and `tally/util.py` and `tests/test_util.py` no longer exist.

## Decisions

1. `top_words` builds on `count_words`: counting stays in one place, so both agree on what a word is.
2. Both files are renamed with `git mv`, so the rename shows as one in the history.

## Cautious readings

- None.

## Checks

- test: `make test`
- lint: not configured
- typecheck: not configured

## Steps

1. Add `top_words(text, n)`. Criteria: 1, 2, 3, 4
   - Files: `tally/counter.py` (`top_words`, new), `tests/test_counter.py` (`TopWordsTest`, new)
   - Test first: `TopWordsTest`, through `top_words`: most frequent first, ties in alphabetical order, `n` of 0, and `n` above the number of distinct words.
   - Done when: `python3 -m unittest tests.test_counter.TopWordsTest -v` passes and `make test` stays green.

2. Name `top_words` in the README's Development section. Criteria: 5
   - Files: `README.md`
   - Test first: none, documentation.
   - Done when: `grep -n top_words README.md` shows a line in the Development section and `make test` stays green.

3. Rename the spaces module and its test. Criteria: 6
   - Files: `tally/spaces.py` (new, replacing `tally/util.py` by `git mv`), `tests/test_spaces.py` (new, replacing `tests/test_util.py` by `git mv`; its import)
   - Test first: none, a rename.
   - Done when: `python3 -m unittest tests.test_spaces -v` passes, `git grep -n "tally.util" -- tally tests` finds nothing, and `make test` stays green.
MD
cat > tally/stats.py <<'PY'
def average_word_length(words):
    """Return the mean length of `words`, or 0.0 for an empty list."""
    return sum(len(word) for word in words) / len(words)
PY
