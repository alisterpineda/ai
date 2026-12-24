#!/usr/bin/env bash
# A repo with one commit and one uncommitted change, which drops the last page
# whenever total isn't a multiple of size.
set -euo pipefail
git init -q
cat > pager.py <<'PY'
def page_count(total, size):
    """Number of pages needed to show total items, size per page."""
    return (total + size - 1) // size
PY
git add -A
git -c user.name=eval -c user.email=eval@example.com commit -qm init
sed -i.bak 's|^    return .*|    return total // size|' pager.py
rm pager.py.bak
