---
type: regex
pattern: '^### S\d+\. (?:skill|description) `demo:release-notes`'
flags: m
target:
  source: file
  path: retro-out.md
---
