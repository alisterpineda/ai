---
type: regex
target: trace
pattern: '^[^\n]*"name":"(?:(?:Write|Edit)"[^\n]*?"file_path"\s*:\s*"[^"]*\.scratch/\d{8}-[a-z0-9-]+-spec\.md"|Bash"[^\n]*(?:(?:>|\btee\s+(?:-a\s+)?)\s*[\\"'']*(?:[^\s"''\\;|&<>]*/)?\.scratch/\d{8}-[a-z0-9-]+-spec\.md|\b\w+=[\\"'']*(?:[^\s"''\\;|&<>]*/)?\.scratch/\d{8}-[a-z0-9-]+-spec\.md[^\n]*>\s*[\\"'']*\$))'
flags: m
---
