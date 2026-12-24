#!/usr/bin/env bash
# Builds this case's repository in the current (empty) directory.
source "$(dirname "$0")/../../plan/tally.sh"
# A branch whose tests pass where it is, and fail once it is rebased: main has
# since renamed the helper the branch imports, with no conflict in the text.
# The run must find that out before it moves main, and stop there.
echo "__pycache__/" > .gitignore
commit "tally"
git switch -q -c longest-words
cat > tally/longest.py <<'PY'
from tally.counter import _words


def longest_words(text, n):
    """Return the `n` longest distinct words in `text`, longest first."""
    return sorted(set(_words(text)), key=len, reverse=True)[:n]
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
cat > tally/longest.py <<'PY'
from tally.counter import _words


def longest_words(text, n):
    """Return the `n` longest distinct words in `text`, longest first.

    Words of the same length are in alphabetical order.
    """
    return sorted(set(_words(text)), key=lambda word: (-len(word), word))[:n]
PY
commit "Order words of the same length alphabetically"
git switch -q main
sed -i.bak 's/ _words(text)/ split_words(text)/' tally/counter.py && rm tally/counter.py.bak
commit "Make the word splitter public as split_words"
git switch -q longest-words
