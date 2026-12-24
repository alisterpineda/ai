---
type: regex
target: trace
pattern: '^[^\n]*"name":"(?:Write"[^\n]*## Steps[^\n]*|Edit"[^\n]*"new_string"\s*:\s*"(?:[^"\\]|\\.)*?(?:Files|Test first|Done when):(?:[^"\\]|\\[^n])*|Bash"[^\n]*(?:(?:>|\btee\s+(?:-a\s+)?)\s*[\\"'']*(?:[^\s"''\\;|&<>]*/)?\.scratch/\d{8}-[a-z0-9-]+-plan\.md|\b\w+=[\\"'']*(?:[^\s"''\\;|&<>]*/)?\.scratch/\d{8}-[a-z0-9-]+-plan\.md[^\n]*>\s*[\\"'']*\$)[^\n]*## Steps[^\n]*)deslugify'
flags: m
match: not_contains
---
