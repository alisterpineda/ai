---
type: regex
pattern: '\t(?:merge longest-words|fetch[^\n]*longest-words[^\n]*main): [Ff]ast-forward'
target:
  source: file
  path: .git/logs/refs/heads/main
---
