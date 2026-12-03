---
type: regex
pattern: '^## Open findings[ \t]*\n[\s\S]*^- 2026-10-01, [0-9a-f]{7,40}: \[fix\] [^\n]*stats\.py'
flags: m
target:
  source: file
  path: .scratch/text-stats-plan.md
---
