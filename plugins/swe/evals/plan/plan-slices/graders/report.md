---
type: regex
pattern: '^\d+ criteria, \d+ steps, 2 slices;[\s\S]*^- Slice 1 of 2: [^\n]*\n- Slice 2 of 2: [\s\S]*^To build it:[ \t]*\n(?:[ \t]*\n)?```[ \t]*\n/swe:implement [^\n`]*-plan\.md slice 1[ \t]*\n```'
flags: m
---
