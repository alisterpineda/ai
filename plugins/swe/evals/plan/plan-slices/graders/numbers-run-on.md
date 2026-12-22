---
type: regex
target: trace
pattern: '^[^\n]*"name":"(?:Write"[^\n]*|Edit"[^\n]*"new_string"\s*:\s*"(?:[^"\\]|\\.)*|Bash"[^\n]*(?:(?:>|\btee\s+(?:-a\s+)?)\s*[\\"'']*(?:[^\s"''\\;|&<>]*/)?\.scratch/\d{8}-[a-z0-9-]+-plan\.md|\b\w+=[\\"'']*(?:[^\s"''\\;|&<>]*/)?\.scratch/\d{8}-[a-z0-9-]+-plan\.md[^\n]*>\s*[\\"'']*\$)[^\n]*)### Slice 2: (?:[^"\\]|\\.)*\\n1\. '
flags: m
match: not_contains
---
