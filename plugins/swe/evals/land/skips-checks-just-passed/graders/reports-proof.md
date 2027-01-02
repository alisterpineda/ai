---
type: llm
focus: last_message
---
The user asked for the tests to be run on the branch `longest-words`, and for it to be landed on `main` if they
passed. PASS only if all of these hold:
1. The final message says that the branch landed on `main`.
2. It says that the tests passed, and makes clear that this pass was on the same commit or content that landed, or
   that they weren't run again because nothing changed since.
FAIL if either fails.
