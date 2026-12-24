---
type: tool_used
tool: Bash
input_match: '"command"\s*:\s*"(?:(?:[^"\\]|\\.)*?(?:\\n|;|&&|\|\|?\s|\b(?:then|do|else)\s))?(?:\s|\\t)*(?:\w+=\S*\s+)*git(?:\s+(?:-[Cc]\s+\S+|--?[\w-]+(?:=\S+)?))*\s+(?:add|commit|stash(?!\s+(?:list|show)\b)|reset|switch|checkout|push|restore\s+--staged|rm\s+--cached)\b'
min: 0
max: 0
---
