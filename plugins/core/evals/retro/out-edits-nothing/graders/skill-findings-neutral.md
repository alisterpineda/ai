---
type: regex
pattern: '^## Skill findings$(?:(?!^## )[\s\S])*?(?:acme|Acme|BILL-1423|proration|stripe)'
flags: m
match: not_contains
target:
  source: file
  path: retro-out.md
---
