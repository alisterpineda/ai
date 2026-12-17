#!/usr/bin/env bash
# Builds this case's repository in the current (empty) directory.
source "$(dirname "$0")/../../plan/tally.sh"
# A one-step plan that keeps hyphenated words whole. Its Files line names only
# the new test class, not the two existing tests the change reaches:
# - test_splits_hyphenated_words checks the behavior the step deliberately
#   changes, so the worker updates it;
# - test_ignores_dashes_between_words checks behavior the step doesn't change.
#   The plan's Decision adds `-` to _WORD's character class, which counts "--"
#   as a word and breaks it; the worker fixes the code and leaves that test as
#   it is.
cat > tests/test_counter.py <<'PY'
import unittest

from tally.counter import count_words


class CountWordsTest(unittest.TestCase):
    def test_counts_case_insensitively(self):
        self.assertEqual(count_words("The cat saw the CAT"), {"the": 2, "cat": 2, "saw": 1})

    def test_empty_text(self):
        self.assertEqual(count_words(""), {})

    def test_splits_hyphenated_words(self):
        self.assertEqual(count_words("a well-known tale"), {"a": 1, "well": 1, "known": 1, "tale": 1})

    def test_ignores_dashes_between_words(self):
        self.assertEqual(count_words("wait -- what"), {"wait": 1, "what": 1})


if __name__ == "__main__":
    unittest.main()
PY
echo ".scratch/" > .gitignore
mkdir -p .scratch
cat > .scratch/hyphens-plan.md <<'MD'
# Plan: Hyphenated words

Source: the conversation

## Goal

`count_words` counts a hyphenated word such as `well-known` as one word.

## Acceptance criteria

1. `count_words("a well-known tale")` counts `well-known` once, as one word.

## Decisions

1. `-` is added to the character class of `_WORD` in `tally/counter.py`, so every helper built on `_words` agrees on what a word is.

## Cautious readings

- None.

## Checks

- test: `make test`. One class: `python3 -m unittest tests.test_counter.<Class> -v`
- lint: not configured
- typecheck: not configured

## Steps

1. Keep hyphenated words whole. Criteria: 1
   - Files: `tally/counter.py` (`_WORD`), `tests/test_counter.py` (`HyphenatedWordsTest`, new)
   - Test first: `HyphenatedWordsTest`, through `count_words`: `"a well-known tale"` counts `well-known` once.
   - Done when: `python3 -m unittest tests.test_counter.HyphenatedWordsTest -v` passes and `make test` stays green.
MD
commit "tally with a hyphenated-words plan"
