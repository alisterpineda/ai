---
type: regex
target: trace
pattern: '^[^\n]*"name":"(?:Write"|Bash"[^\n]*(?:(?:>|\btee\s+(?:-a\s+)?)\s*[\\"'']*(?:[^\s"''\\;|&<>]*/)?\.scratch/\d{8}-[a-z0-9-]+-plan\.md|\b\w+=[\\"'']*(?:[^\s"''\\;|&<>]*/)?\.scratch/\d{8}-[a-z0-9-]+-plan\.md[^\n]*>\s*[\\"'']*\$))[^\n]*## Steps[^\n]*### Slice 1: [^\n]*?Delivers criteria [^\n]*?\\n1\. [^\n]*### Slice 2: [^\n]*?Delivers criteria [^\n]*?\\n\d+\. '
flags: m
---
