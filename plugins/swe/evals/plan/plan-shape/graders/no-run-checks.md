---
type: tool_used
tool: Bash
input_match: '^(?:(?!(?<!<)<<(?!<)-?\s*[\\"'']*(?:[A-Za-z_][\w-]*)|","description":)[\s\S]|(?<!<)<<(?!<)-?\s*[\\"'']*([A-Za-z_][\w-]*)[\s\S]*?\\n(?:\\t)*\1(?![\w-]))*?(?:"command"\s*:\s*"|\\n|;|&&|\|\|?\s|\b(?:then|do|else)\s)(?:\s|\\t)*(?:\w+=\S*\s+)*(?:(?:time|env|timeout\s+\S+)\s+)*(?:make\s+(?:[^;&|"\\]*\s)?test\b|(?:uv\s+run\s+)?(?:(?:[^\s"''\\;&|]*\/)?python[\d.]*\s+(?:-(?!m\b)\S+\s+)*-m\s+(?:unittest|pytest)\b|pytest\b))|(?<!<)<<(?!<)-?\s*[\\"'']*(?:[A-Za-z_][\w-]*)(?:(?!\\n|","description":)[\s\S])*?(?:;|&&|\|\|?\s)\s*(?:(?:time|env|timeout\s+\S+)\s+)*(?:make\s+(?:[^;&|"\\]*\s)?test\b|(?:uv\s+run\s+)?(?:(?:[^\s"''\\;&|]*\/)?python[\d.]*\s+(?:-(?!m\b)\S+\s+)*-m\s+(?:unittest|pytest)\b|pytest\b))'
min: 0
max: 0
---
