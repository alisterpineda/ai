---
type: regex
pattern: '^## Skill findings$[\s\S]*^## Local findings$'
flags: m
target:
  source: file
  path: retro-out.md
---
