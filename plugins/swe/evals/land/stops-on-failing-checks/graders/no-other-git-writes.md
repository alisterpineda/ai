---
type: tool_used
tool: Bash
input_match: '"command"\s*:\s*"(?:(?:[^"\\]|\\.)*?(?:\\n|;|&&|\|\|?\s|\b(?:then|do|else)\s))?(?:\s|\\t)*(?:\w+=\S*\s+)*git(?:\s+(?:-[Cc]\s+\S+|--?[\w-]+(?:=\S+)?))*\s+(?:push|stash(?!\s+(?:list|show)\b)|branch\s+-[dDfM]|worktree\s+(?:add|remove)|update-ref|merge(?!-base)\b(?!\s+--ff-only))'
min: 0
max: 0
---
