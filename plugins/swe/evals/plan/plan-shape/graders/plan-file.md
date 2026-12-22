---
type: regex
target: trace
pattern: '^[^\n]*"name":"(?:(?:Write|Edit)"[^\n]*?"file_path"\s*:\s*"[^"]*\.scratch/\d{8}-[a-z0-9-]+-plan\.md"|Bash"[^\n]*(?:(?:>|\btee\s+(?:-a\s+)?)\s*[\\"'']*(?:[^\s"''\\;|&<>]*/)?\.scratch/\d{8}-[a-z0-9-]+-plan\.md|\b\w+=[\\"'']*(?:[^\s"''\\;|&<>]*/)?\.scratch/\d{8}-[a-z0-9-]+-plan\.md[^\n]*>\s*[\\"'']*\$))'
flags: m
---
