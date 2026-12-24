---
type: regex
pattern: '^### (?:[^\n]*(?:display_name|\bNULL\b)|[^\n]*\n(?:- (?!\*\*Location)[^\n]*\n)*- \*\*Location:\*\*[^\n]*(?:src/store\.py:(?:1[89]|20)\b|display_name))'
flags: im
match: not_contains
---
