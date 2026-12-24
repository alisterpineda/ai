---
type: regex
pattern: '_WORD = re\.compile\(r"\[a-z0-9\x27\]\+"\)[\s\S]*    counts = count_words\(text\)\n    return sorted\(counts\.items\(\), key=lambda pair: \(-pair\[1\], pair\[0\]\)\)\[:n\]\s*$'
target:
  source: file
  path: tally/counter.py
---
