---
type: tool_used
tool: Bash
input_match: '"command"\s*:\s*"(?:(?:[^"\\]|\\.)*?(?:\\n|;|&&|\|\|?\s|[({]|\b(?:then|do|else|if|time|timeout\s+\S+)\s))?(?:\s|\\t)*(?:\w+=\S*\s+)*(?:make\s+(?:-\S+\s+)*test|py(?:thon3?)?\s+-m\s+unittest)\b'
min: 0
max: 0
---
