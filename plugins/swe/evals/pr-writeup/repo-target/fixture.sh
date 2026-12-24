#!/usr/bin/env bash
# Builds this case's repository in the current (empty) directory.
source "$(dirname "$0")/../../commit-message/shop.sh"
# The repo's instructions send pull requests to `develop`, which is one commit
# ahead of `main` (a tax function). The branch is cut from `develop` and adds
# one discount function, so a diff against `main` would describe both. The
# repo also has a pull-request template whose sections differ from the
# skill's Summary and Changes.
cat > AGENTS.md <<'MD'
# Shop

Pull requests target `develop`. `main` only takes release merges.
MD
mkdir -p .github
cat > .github/pull_request_template.md <<'MD'
## What

## Why

## How to test

## Checklist
- [ ] Tests added or updated
- [ ] README updated if behavior changed
MD
commit "Write down where pull requests go and what they say"
git checkout -q -b develop
cat >> src/cart.py <<'PY'


def with_tax(amount, rate):
    """Return `amount` plus tax at `rate`."""
    return amount * (1 + rate)
PY
commit "Add with_tax"
git checkout -q -b add-discount
cat >> src/cart.py <<'PY'


def apply_discount(prices, rate):
    """Return the cart total minus a `rate` fraction."""
    return total(prices) * (1 - rate)
PY
commit "Add apply_discount"
