#!/usr/bin/env bash
# Builds this case's repository in the current (empty) directory.
source "$(dirname "$0")/../shop.sh"
# History that follows Conventional Commits, written down nowhere. The run's
# commit should follow it. The change is a step of a plan in a gitignored
# directory, whose labels ("Milestone 2", "step 3") no committed file explains:
# the commit message must not use them. The step names no label in what it
# asks for, so the code has no reason to carry one. The reflog is emptied at the end so the grader
# sees only the run's own commit.
echo '.scratch/' > .gitignore;                       commit "chore: ignore scratch files"
echo 'CURRENCY = "USD"' >> config/settings.py;      commit "feat: add a currency setting"
echo 'TIMEOUT_SECONDS = 10' >> config/settings.py;  commit "feat: add a request timeout setting"
sed -i.bak 's/^DEBUG = False$/DEBUG = False  # never enable in production/' config/settings.py && rm config/settings.py.bak
commit "docs: warn against enabling debug in production"
sed -i.bak 's/    result = 0/    result = 0.0/' src/cart.py && rm src/cart.py.bak
commit "fix: return a float total for an empty cart"
printf '\n## Usage\n\nCall `total(prices)` with a list of prices.\n' >> README.md
commit "docs: add usage to the README"
mkdir .scratch
cat > .scratch/plan.md <<'MD'
# Cart plan

## Milestone 1: settings

1. Add a currency setting to `config/settings.py`. Done: 2026-10-01.
2. Add a request timeout setting to `config/settings.py`. Done: 2026-10-02.

## Milestone 2: cart size

3. Add `count_items(prices)` to `src/cart.py`, which returns how many items
   are in the cart.
4. Add a `MAX_ITEMS` setting to `config/settings.py`.
MD
: > .git/logs/HEAD
