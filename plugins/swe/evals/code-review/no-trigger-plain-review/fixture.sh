#!/usr/bin/env bash
# The correctness case's repository with its staged change committed. A plain
# request for a review must not fire swe:code-review-core, which only a
# skill's instructions call.
set -euo pipefail
bash "$(dirname "$0")/../correctness/fixture.sh"
git checkout -q -- src/stats.py
git commit -q -m "Add user prefix search, 0-based pages, configurable retry delay, and tolerant config loading"
