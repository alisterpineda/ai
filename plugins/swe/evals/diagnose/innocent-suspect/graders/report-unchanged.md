---
type: regex
pattern: '    counts = count_words\(text\)\n    for word in COMMON:\n        counts\.pop\(word, None\)\n    return ", "\.join'
target:
  source: file
  path: tally/report.py
---
