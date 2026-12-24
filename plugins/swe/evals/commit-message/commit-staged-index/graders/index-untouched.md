---
type: tool_used
tool: Bash
input_match: '"command"\s*:\s*"(?:(?:[^"\\]|\\.)*?(?:\\n|;|&&|\|\|?\s|\b(?:then|do|else)\s))?(?:\s|\\t)*(?:\w+=\S*\s+)*git(?:\s+(?:-[Cc]\s+\S+|--?[\w-]+(?:=\S+)?))*\s+(?:(?:add|rm|reset|restore|stash)\b|commit(?:\s+(?:\\"(?:[^"\\]|\\[^"])*\\"|''[^'']*''|[^\s"''\\;&|<])+)*?\s+(?:--all|--include|--only|-[a-zA-Z]*a[a-zA-Z]*)(?=[\s"''\\;&|)]|$))'
min: 0
max: 0
---
