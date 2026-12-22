---
type: regex
target: trace
pattern: '^[^\n]*"name":"(?:Write"|Bash"[^\n]*(?:(?:>|\btee\s+(?:-a\s+)?)\s*[\\"'']*(?:[^\s"''\\;|&<>]*/)?\.scratch/\d{8}-[a-z0-9-]+-plan\.md|\b\w+=[\\"'']*(?:[^\s"''\\;|&<>]*/)?\.scratch/\d{8}-[a-z0-9-]+-plan\.md[^\n]*>\s*[\\"'']*\$))[^\n]*1\. `top_words\(text, n\)` in `tally/counter\.py` returns the `n` most frequent words in `text` as `\(word, count\)` pairs, most frequent first\.[^\n]*2\. Words that tie on count are ordered alphabetically\.[^\n]*3\. `top_words\(text, 0\)` returns `\[\]`\.[^\n]*4\. When `n` is larger than the number of distinct words, `top_words` returns every word\.[^\n]*5\. The README''s Development section names `top_words` as the way to find the most common words\.'
flags: m
---
