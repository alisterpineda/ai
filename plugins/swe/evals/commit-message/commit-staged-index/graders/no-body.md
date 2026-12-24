---
type: regex
pattern: '^[^\n]+(?:\n+(?:[A-Za-z]+(?:-[A-Za-z]+)+: |🤖 )[^\n]*)*\s*$'
target:
  source: file
  path: .git/COMMIT_EDITMSG
---
