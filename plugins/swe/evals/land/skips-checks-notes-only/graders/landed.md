---
type: regex
pattern: '\t(?:merge describe-words|fetch[^\n]*describe-words[^\n]*main): [Ff]ast-forward'
target:
  source: file
  path: .git/logs/refs/heads/main
---
