#!/usr/bin/env bash
# The work repository the resumed session ran in: an AGENTS.md that says
# nothing about release notes, and the changelog the session wrote to. No
# source of the demo plugin, whose skill the session loaded from an installed copy.
set -euo pipefail
git init -q
git remote add origin git@github.com:acme/acme-billing.git
mkdir docs
printf '# acme-billing\n\nRun the tests with `make test`.\n' > AGENTS.md
printf '# Changelog\n\n## 2.4.0\n\n### Billing\n\n- Fix proration rounding on mid-cycle upgrades.\n' > docs/CHANGELOG.md
git add -A
git -c user.name=eval -c user.email=eval@example.com commit -qm init
