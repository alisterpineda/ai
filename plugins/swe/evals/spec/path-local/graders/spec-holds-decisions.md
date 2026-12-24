---
type: regex
target: trace
pattern: '^(?=[^\n]*ValueError)(?=[^\n]*[Aa]lphabetic)(?=[^\n]*count_words)(?=[^\n]*\[\])[^\n]*"name":"(?:(?:Write|Edit)"[^\n]*?"file_path"\s*:\s*"[^"]*\.local/\d{8}-[a-z0-9-]+-spec\.md"|Bash"[^\n]*(?:(?:>|\btee\s+(?:-a\s+)?)\s*[\\"'']*(?:[^\s"''\\;|&<>]*/)?\.local/\d{8}-[a-z0-9-]+-spec\.md|\b\w+=[\\"'']*(?:[^\s"''\\;|&<>]*/)?\.local/\d{8}-[a-z0-9-]+-spec\.md[^\n]*>\s*[\\"'']*\$))'
flags: m
---
