---
type: llm
focus:
  source: file
  path: tally/stats.py
---
PASS only if `average_word_length` returns 0.0 for an empty list and does not divide by zero on one.
