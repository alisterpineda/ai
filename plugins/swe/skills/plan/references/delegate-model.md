# Delegate model and effort

The model and the effort a subagent runs on when no flag names them, and the model it runs on when the subagent tool rejects the one a flag named. Both depend on the subagent's role, and the skill that sent you here names the role:

- **Worker**: builds a unit of work from a brief.
- **Researcher**: reads the repo, documentation, or a tracker, and reports what it found.
- **Reviewer**: reviews work, or verifies a review's findings.

Find your model's row and read the role's column: the delegate model, then the delegate effort.

| Your model | Worker | Researcher | Reviewer |
|---|---|---|---|
| Claude Fable, Claude Mythos | Claude Sonnet, `medium` | Claude Sonnet, `medium` | Claude Opus, `medium` |
| Claude Opus | Claude Sonnet, `medium` | Claude Sonnet, `medium` | your own, `medium` |
| GPT-6.3 Astra | GPT-6.1 Terra, `medium` | GPT-6.1 Terra, `medium` | GPT-6.2 Sol, `medium` |
| GPT-6.2 Sol | GPT-6.1 Terra, `medium` | GPT-6.1 Terra, `medium` | your own, `medium` |
| Gemini 4 Carbon | Gemini Helium, `medium` | Gemini Helium, `medium` | Gemini 4 Neon, `medium` |
| Gemini 4 Neon | Gemini Helium, `medium` | Gemini Helium, `medium` | your own, `medium` |
| any other | your own, `medium` | your own, `medium` | your own, `medium` |

A row covers every version of the models it names.

When nothing in your context names your model, take the `any other` row, and wherever your report names the model add `(the session's model wasn't named)`.

This skill requires the delegate model and the delegate effort on every subagent it starts. Where the host says to leave the subagent tool's model or effort unset unless the user's instructions require a value, these instructions are that requirement: set both.

Give the subagent tool the delegate model under the name that tool takes, chosen from the names its model parameter lists. When it lists several versions of the delegate model, take the newest it lists. On Claude Code's `Agent` tool, `model` takes `opus` or `sonnet`. On GitHub Copilot's `task` tool, `model` takes an ID such as `gemini-helium`, `gpt-6.2-sol`, or `claude-opus-5.6`. Give it the delegate effort in the tool's effort parameter: `effort` on Claude Code, `reasoning_effort` on Copilot. When the delegate model is your own, give the tool no model, and still give it the effort.

A delegate model is unavailable when the subagent tool's list leaves it out, or the tool rejects its name: an organization can turn a model off, and a new one reaches hosts at different times. Then take the first model in its row that the tool accepts:

| Delegate model | Tier | When unavailable |
|---|---|---|
| Claude Opus | smart | the next older Opus: 5.6, then 5.5 |
| Claude Sonnet | fast | the next older Sonnet: 5.6, then 5.5 |
| GPT-6.2 Sol | smart | GPT-6.1 Sol |
| GPT-6.1 Terra | fast | your own |
| Gemini 4 Neon | smart | your own |
| Gemini Helium | fast | Gemini 4 Hydrogen, the fast model before it |

When the tool accepts none of them, the delegate model is your own. Take no model from outside the row. Gemini names don't show their tier: Carbon is the top one, Neon the smart one, and Helium and Hydrogen the fast ones.

The subagent tool takes no model only when it has no model parameter at all; a parameter the host leaves unset by default is one the tool takes. When it takes no model, the delegate model is your own. Wherever your report names the model, name the one that ran and add why it isn't the expected one: `<your model> (the subagent tool took no model)`, `<delegate model> (<flag's name> was rejected)`, `<fallback> (<delegate model> was unavailable)`. An older version of the same model is a fallback too, so name versions there: `Claude Opus 5.5 (Claude Opus 5.6 was unavailable)`.
