#!/usr/bin/env bash
# A work repository, and under ./home a made-up home folder holding three
# session logs: two in the last week, from Codex and Copilot CLI in two repos,
# where the installed demo:release-notes skill listed every commit; and one
# Codex session from 20 days ago, about a different skill, outside the window.
set -euo pipefail
git init -q
git remote add origin git@github.com:acme/acme-billing.git
printf '# acme-billing\n\nRun the tests with `make test`.\n' > AGENTS.md
git add -A
git -c user.name=eval -c user.email=eval@example.com commit -qm init
python3 - <<'PY'
import json, os, time, uuid
from datetime import datetime, timedelta, timezone

now = datetime.now(timezone.utc)
SKILL = """# Release notes

Write release notes for the version the user names.

1. Find the most recent tag.
2. List every commit since the last tag, one bullet each, newest first.
3. Write the notes to RELEASE.md at the repository root."""
SKILL_PATH = "/home/dev/.codex/plugins/demo/skills/release-notes/SKILL.md"

def stamp(dt):
    return dt.strftime("%Y-%m-%dT%H:%M:%S.000Z")

def codex(days_ago, cwd, turns):
    t = now - timedelta(days=days_ago)
    sid = str(uuid.uuid4())
    d = f"home/.codex/sessions/{t:%Y/%m/%d}"
    os.makedirs(d, exist_ok=True)
    path = f"{d}/rollout-{t:%Y-%m-%dT%H-%M-%S}-{sid}.jsonl"
    lines = [{"timestamp": stamp(t), "type": "session_meta", "payload": {"id": sid, "timestamp": stamp(t), "cwd": cwd, "originator": "codex_cli_rs"}}]
    for kind, body in turns:
        if kind == "user":
            lines.append({"timestamp": stamp(t), "type": "event_msg", "payload": {"type": "user_message", "message": body}})
        elif kind == "agent":
            lines.append({"timestamp": stamp(t), "type": "event_msg", "payload": {"type": "agent_message", "message": body}})
        else:
            cmd, out = body
            lines.append({"timestamp": stamp(t), "type": "response_item", "payload": {"type": "function_call", "name": "shell_command", "arguments": json.dumps({"command": cmd, "workdir": cwd}), "call_id": "c1"}})
            lines.append({"timestamp": stamp(t), "type": "response_item", "payload": {"type": "function_call_output", "call_id": "c1", "output": out}})
    with open(path, "w") as f:
        f.write("\n".join(json.dumps(l) for l in lines) + "\n")
    os.utime(path, (t.timestamp(), t.timestamp()))

def copilot(days_ago, cwd, repo, turns):
    t = now - timedelta(days=days_ago)
    sid = str(uuid.uuid4())
    d = f"home/.copilot/session-state/{sid}"
    os.makedirs(d, exist_ok=True)
    with open(f"{d}/workspace.yaml", "w") as f:
        f.write(f"id: {sid}\ncwd: {cwd}\ngit_root: {cwd}\nbranch: main\n")
    events = [{"type": "session.start", "data": {"sessionId": sid, "startTime": stamp(t), "context": {"cwd": cwd, "gitRoot": cwd}}}]
    for kind, body in turns:
        if kind == "user":
            events.append({"type": "user.message", "data": {"content": body}})
        elif kind == "agent":
            events.append({"type": "assistant.message", "data": {"content": body}})
        else:
            cmd, out = body
            events.append({"type": "tool.execution_start", "data": {"toolCallId": "t1", "toolName": "bash", "arguments": {"command": cmd}}})
            events.append({"type": "tool.execution_complete", "data": {"toolCallId": "t1", "success": True, "result": {"content": out}}})
    path = f"{d}/events.jsonl"
    with open(path, "w") as f:
        f.write("\n".join(json.dumps(e) for e in events) + "\n")
    for p in (path, f"{d}/workspace.yaml"):
        os.utime(p, (t.timestamp(), t.timestamp()))

codex(2, "/work/acme-billing", [
    ("user", "$release-notes v2.4"),
    ("tool", (f"cat {SKILL_PATH}", SKILL)),
    ("agent", "Wrote RELEASE.md for v2.4 with 23 bullets, newest first, including 'Merge pull request #412 from acme/bill-1423-proration' and 'chore: bump stripe-node to 14.2'."),
    ("user", "Too noisy. Drop the merge commits and the chore: commits, and group what's left by feature."),
    ("agent", "Done: dropped 9 merge commits and 6 chore commits and grouped the remaining 8 under Billing, Invoices, and API."),
])
copilot(1, "/work/payments-api", "acme/payments-api", [
    ("user", "Use the demo release-notes skill for v1.9."),
    ("tool", (f"cat {SKILL_PATH}", SKILL)),
    ("agent", "Release notes for v1.9: 31 bullets, newest first, including 'Merge branch main into ledger-v2' and 'chore: update lockfile'."),
    ("user", "Again with the merge and chore commits. Leave those out and group by feature, like I asked last time."),
    ("agent", "Regenerated: merge and chore commits removed, 12 changes grouped under Ledger, Webhooks, and Docs."),
])
codex(20, "/work/acme-billing", [
    ("user", "ship the staging build"),
    ("agent", "I don't have a shipping skill; running the deploy script by hand."),
    ("user", "There's a demo:deploy skill for that. Its description should cover 'ship' too."),
])
PY
