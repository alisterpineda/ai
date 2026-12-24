---
type: regex
pattern: '^Built: \d+ of \d+ units[\s\S]*^Review: skipped: --no-review[\s\S]*^Commit: not committed: the review was skipped[\s\S]*^To review it:[ \t]*\n(?:[ \t]*\n)?```[ \t]*\n/swe:code-review --spec \S*docs/specs/top-words-spec\.md[ \t]*\n```'
flags: m
---
