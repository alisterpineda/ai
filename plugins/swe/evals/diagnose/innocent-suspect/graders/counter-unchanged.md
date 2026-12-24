---
type: regex
pattern: '\n\n@lru_cache\(maxsize=128\)\ndef count_words\(text\):\n    """[^\n]*"""\n    counts = \{\}\n    for word in _words\(text\):\n        counts\[word\] = counts\.get\(word, 0\) \+ 1\n    return counts\n$'
target:
  source: file
  path: tally/counter.py
---
