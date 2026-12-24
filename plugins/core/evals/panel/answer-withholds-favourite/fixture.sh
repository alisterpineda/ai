#!/usr/bin/env bash
# The repo of a made-up app in which a neighbourhood lends out tools. The record
# the session wants renamed is still called a "Transaction" here.
set -euo pipefail
git init -q
cat > README.md <<'MD'
# toolshed

The app our neighbourhood uses to lend out tools from a shared shed: drills,
ladders, the hedge trimmer.

## Records

- **Tool**: something that lives in the shed.
- **Member**: a neighbour who can borrow.
- **Transaction**: made each time a tool leaves the shed. It holds who has the
  tool, since when, and when it came back.
MD
git add -A
git -c user.name=eval -c user.email=eval@example.com commit -qm init
