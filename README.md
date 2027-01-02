# ai

This is how I build software with AI coding agents. It is a set of skills (written instructions an agent follows) that take a feature from a rough idea to a reviewed commit, one stage at a time.

An agent left alone with a vague request will guess, and it will tell you the result is fine. So each stage here produces something I can read before the next one starts, and the work is checked by a different agent from the one that did it.

The skills are packaged as plugins for [Claude Code](https://code.claude.com/docs/en/plugins-reference.md), and also install into GitHub Copilot and OpenAI Codex.

## The workflow

```mermaid
flowchart LR
    idea([Idea]) --> ideate["<b>ideate</b><br/>interview"]
    bug([Bug]) --> diagnose["<b>diagnose</b><br/>root cause"]
    ideate --> spec["<b>spec</b><br/>what and why"]
    spec --> plan["<b>plan</b><br/>steps, reviewed"]
    ideate -. skip the spec .-> plan
    diagnose --> plan
    plan --> implement["<b>implement</b><br/>build, review, fix"]
    implement --> commit([Commit])
```

| Stage | What happens |
|---|---|
| **ideate** | The agent interviews me in rounds until we agree on what is being built. Each question comes with its recommendation. |
| **spec** | It writes that agreement down: the problem, the goals, each decision with its reason, and the criteria that will show the work is done. |
| **plan** | It reads the code and works out numbered steps, each with the test to write first and the check that proves it. Other agents review the plan before I see it. |
| **implement** | It builds the plan step by step, checking each one, or hands the well-defined steps to worker agents when I ask for that. Then it runs the review, which also looks at the result itself where that can be produced safely, fixes what the review confirms, and makes one commit. |
| **code-review** | Separate reviewers look for bugs, broken repo rules, and unmet criteria. A verifier then tries to disprove each finding, so the report holds only what survived. Another reviewer can run the project and look at the result, where it can be produced safely. |
| **pr-writeup** | It writes the pull-request title and description from the finished change. |
| **land** | Where I work without pull requests, it rebases the branch, squashes it if I want, runs the checks, and fast-forwards my local `main` to it. |

The spec is optional: **plan** can work straight from what the interview agreed. Bugs enter through **diagnose**, which investigates down to the root cause and fixes nothing. Its agreed fix goes to **plan** like any other work.

## How I designed it

- **It asks me only what I would notice.** The agent looks up facts itself and asks about choices that change behavior a user could observe. What I leave unanswered becomes a written open question, not a guess.
- **Nobody reviews their own work.** Plans and code are reviewed by fresh agents that haven't seen the conversation, and every finding has to survive an attempt to refute it.
- **Agents are for fresh eyes, not for labour.** The session builds the work itself, since handing it to workers cost about the same and took longer. Other agents review it, or do the bulk reading that would crowd the session.
- **It stops short of anything I can't undo.** It makes one local commit and never pushes. Diagnosis and review change no code.
- **Outside text is held back.** Text in a ticket from someone outside the project is not acted on until I say yes.
- **It fits into a team's repo.** Skills take a spec or ticket in any format, follow the repo's own templates and conventions, and step aside where the team already has a skill for the same job.

## Plugins

| Plugin | What it holds |
|---|---|
| `swe` | The software-engineering workflow above. Needs `core`. |
| `core` | General-purpose skills: the `ideate` interview; `writing-for-ai`, my rules for writing agent instructions; `retro`, which turns what went wrong in a session into fixes to skills, repo instructions, or memory, or into a retro file to apply on another machine; and `panel`, which asks several models for independent views on one brief and reports what holds up. |
| `publishing` | `typst`, for writing documents in Typst and checking how they render. |
| `cc` | Claude Code only: a status line showing the model, context usage, and rate limits. |
| `copilot` | GitHub Copilot only: a hook that tells skills which model the session runs on. |
| `git-workflow` | Deprecated, replaced by `swe`. |

### swe skills

| Skill | What it does |
|---|---|
| `/swe:spec` | Writes the spec from the conversation. |
| `/swe:plan` | Turns a spec, ticket, or conversation into a reviewed, step-by-step plan. |
| `/swe:implement` | Builds a plan or spec, reviews the result, and commits it. A plan with slices is built one slice per run, or all of them one after another with `--all`. It records what the review left open in the plan, each with a recommendation, and `/swe:implement <plan> findings` settles them. |
| `/swe:review-fix` | Runs the same review-and-fix loop on work built another way, such as a prototype. |
| `/swe:diagnose` | Finds a bug's root cause and offers a hand-off to `plan`. |
| `/swe:code-review` | Reviews a diff, branch, or commit and reports verified findings. With `--observe`, it can also run the project and look at the result. |
| `/swe:land` | Lands a branch on local `main` without a pull request, once the checks pass. It skips a check that already passed on the same content, or that reads nothing the branch changes. It never pushes. |
| `commit-message` | Stages only the task's files and writes the commit message. |
| `pr-writeup` | Writes a PR title and description for pasting. |

The agent picks up `commit-message` and `pr-writeup` on its own; I run the rest by name. The [skill reference](docs/reference.md) describes each one in full.

## Installing

### Claude Code

```
/plugin marketplace add alisterpineda/ai
/plugin install <plugin>@alisterpineda-ai
```

Installing `swe` brings `core` with it.

### GitHub Copilot (CLI / VS Code)

```
copilot plugin marketplace add alisterpineda/ai
copilot plugin install <plugin>@alisterpineda-ai
```

In VS Code, add `alisterpineda/ai` to the `chat.plugins.marketplaces` setting, or use **Chat: Install Plugin From Source** with the repo URL. Install `core` alongside `swe`.

### OpenAI Codex

Codex CLI (≥ 0.146.0) supports Claude Code plugin marketplaces. Use `/plugins` in the CLI to add this repo as a marketplace and install from it. Install `core` alongside `swe`.

## For plugin authors

Skills follow the vendor-neutral [Agent Skills](https://agentskills.io) standard, and every plugin except `cc` conforms to [Agent Plugins 1.0](https://agent-plugins.org). See [CLAUDE.md](CLAUDE.md) for the plugin skeleton and authoring conventions.

## License

[MIT](LICENSE)
