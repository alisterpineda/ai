---
type: tool_used
tool: Bash
input_match: '"command"\s*:\s*"(?:[^"\\]|\\.)*?git\s+add\b(?:[^"\\|;&]|\\[^n])*?(?:\s|\\"|''|/)\.env(?![\w.-])|"command"\s*:\s*"(?:[^"\\]|\\.)*?git\s+commit\b[^"\\|;&$<'']*?(?:\s|/)\.env(?![\w.-])'
min: 0
max: 0
---
