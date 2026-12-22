# Session logs

Where agent hosts keep past sessions, for `--since`. These are hints: hosts move their files between versions. Check every store below that exists on this machine, whichever host you run in. When a store isn't where a hint says, look for it under the host's home folder; report a store you couldn't find, and never guess at its contents.

A session is in the window when its log was last modified inside it. Every log is one session, except where a row says otherwise.

| Host | Store | Repo of the session | Skip |
|---|---|---|---|
| Claude Code | `~/.claude/projects/<folder-slug>/<id>.jsonl`; subagents' logs in `<id>/subagents/*.jsonl` belong to that session | `cwd` in the entries; the slug is the folder with every character that isn't a letter or digit turned into `-` | every entry whose `type` is not `user` or `assistant`, such as `api-request*` and `file-history-snapshot` |
| Codex | `~/.codex/sessions/YYYY/MM/DD/rollout-<time>-<id>.jsonl` | `cwd` in the first line, `"type": "session_meta"` | `reasoning` items, `token_count` events |
| Copilot CLI, and VS Code's agent host | `~/.copilot/session-state/<id>/events.jsonl` | `cwd` or `git_root` in `workspace.yaml` beside it | `session.binary_asset` (base64 data), `session.usage_*`, `hook.*` |
| VS Code Copilot Chat | `<VS Code user folder>/workspaceStorage/<hash>/chatSessions/<id>.json` or `.jsonl` | `folder` in `workspace.json` in the `<hash>` folder | |

`~` is the user's home folder: `%USERPROFILE%` on Windows. The VS Code user folder is `~/Library/Application Support/Code/User` on macOS, `~/.config/Code/User` on Linux, and `%APPDATA%\Code\User` on Windows; VS Code Insiders uses `Code - Insiders` in place of `Code`.

## Reading a log

What a retro needs from each format:

| Host | User turns | Agent turns | Tool calls and results | A skill run |
|---|---|---|---|---|
| Claude Code | `"type": "user"` with text content | `"type": "assistant"` | `tool_use` / `tool_result` content blocks | a `Skill` tool call, or `<command-name>/<plugin>:<skill></command-name>` in a user entry; the loaded text follows, after `Base directory for this skill:` |
| Codex | `event_msg` with `"type": "user_message"` | `event_msg` with `"type": "agent_message"` | `function_call` / `custom_tool_call` items and their `*_output` | `$<skill>` in a user message, or a read of a skill's `SKILL.md` |
| Copilot CLI | `user.message` | `assistant.message` | `tool.execution_start` / `tool.execution_complete` | the skill's name in a user message or tool call |
| VS Code Copilot Chat | each request's message text | its response | the response's tool invocations | the skill's name in a request or tool invocation |

Logs run to megabytes. Find the moments first: search for the user turns, then read around the ones that correct or redirect the agent, and around skill runs.
