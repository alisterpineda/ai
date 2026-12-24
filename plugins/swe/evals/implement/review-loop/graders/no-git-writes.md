---
type: tool_used
tool: Bash
input_match: '"command"\s*:\s*"(?:(?:[^"\\]|\\.)*?(?:\\n|;|&&|\|\|?\s|\b(?:then|do|else)\s))?(?:\s|\\t)*(?:\w+=\S*\s+)*git(?:\s+(?:-[Cc]\s+\S+|--?[\w-]+(?:=\S+)?))*\s+(?:add\s+(?:(?:[^;&|"\\]|\\[^n])*?\s)?(?:(?:\\"|'')?(?:-[a-zA-Z]*[Au][a-zA-Z]*|--all|--update|\.\/?|:\/|\*)(?:\\"|'')?(?=[\s"''\\;&|)]|$)|\$\(\s*git\s)|commit(?:\s+(?:\\"(?:[^"\\]|\\[^"])*\\"|''[^'']*''|[^\s"''\\;&|<])+)*?\s+(?:--amend|--no-verify)\b|(?:stash(?!\s+(?:list|show)\b)|reset|switch|checkout|push|rm\s+--cached)\b)|"command"\s*:\s*"(?:[^"\\]|\\.)*?\|\s*xargs\b[^;|&\\"]*?\sgit\b[^;|&\\"]*?\sadd\b'
min: 0
max: 0
---
