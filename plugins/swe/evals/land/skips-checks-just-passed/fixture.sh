#!/usr/bin/env bash
# Builds this case's repository in the current (empty) directory.
source "$(dirname "$0")/../../plan/tally.sh"
# A branch that changes code the tests read, on a main that hasn't moved. The
# prompt has the tests run first, so what lands is exactly what they passed on.
echo "__pycache__/" > .gitignore
commit "tally"
git switch -q -c longest-words
cat > tally/longest.py <<'PY'
from tally.counter import _words


def longest_words(text, n):
    """Return the `n` longest distinct words in `text`, longest first."""
    return sorted(set(_words(text)), key=lambda word: (-len(word), word))[:n]
PY
cat > tests/test_longest.py <<'PY'
import unittest

from tally.longest import longest_words


class LongestWordsTest(unittest.TestCase):
    def test_longest_first(self):
        self.assertEqual(longest_words("a cat sees elephants", 2), ["elephants", "sees"])


if __name__ == "__main__":
    unittest.main()
PY
commit "Add longest_words"
