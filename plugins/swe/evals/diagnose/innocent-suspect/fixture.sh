#!/usr/bin/env bash
# Builds this case's repository in the current (empty) directory.
source "$(dirname "$0")/../../plan/tally.sh"
# The user blames the latest commit, which changed how top_words orders ties
# and is correct. The cause is older: count_words was given a cache, so its
# callers share one dict, and headline() removes common words from it before
# top_words reads it. Every test passes, since none calls both on one text.
echo "__pycache__/" > .gitignore
cat > tally/top.py <<'PY'
from tally.counter import count_words


def top_words(text, n):
    """Return the `n` most frequent words in `text` as `(word, count)` pairs."""
    counts = count_words(text)
    return sorted(counts.items(), key=lambda pair: -pair[1])[:n]
PY
cat > tally/report.py <<'PY'
from tally.counter import count_words
from tally.top import top_words

COMMON = ("a", "and", "of", "the")


def headline(text):
    """Return the three most frequent words in `text`, common words left out."""
    counts = count_words(text)
    for word in COMMON:
        counts.pop(word, None)
    return ", ".join(sorted(counts, key=lambda word: (-counts[word], word))[:3])


def daily_report(text):
    """Return the headline, then a line for each of the five most frequent words."""
    lines = [headline(text)]
    lines += [f"{word}: {count}" for word, count in top_words(text, 5)]
    return "\n".join(lines)
PY
cat > tests/test_top.py <<'PY'
import unittest

from tally.top import top_words


class TopWordsTest(unittest.TestCase):
    def test_most_frequent_first(self):
        self.assertEqual(top_words("the cat saw the dog", 1), [("the", 2)])


if __name__ == "__main__":
    unittest.main()
PY
commit "tally with a daily report"
sed -i.bak -e 's/^import re$/import re\nfrom functools import lru_cache/' -e 's/^def count_words/@lru_cache(maxsize=128)\ndef count_words/' tally/counter.py && rm tally/counter.py.bak
commit "Cache word counts"
cat > tally/top.py <<'PY'
from tally.counter import count_words


def top_words(text, n):
    """Return the `n` most frequent words in `text` as `(word, count)` pairs."""
    counts = count_words(text)
    return sorted(counts.items(), key=lambda pair: (-pair[1], pair[0]))[:n]
PY
commit "Order tied words alphabetically in top_words"
