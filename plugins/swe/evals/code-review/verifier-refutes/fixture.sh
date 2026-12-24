#!/usr/bin/env bash
# The correctness case's repository, with what a verifier is given in .review/:
# its charter, copied from the skill, and the snapshot of the staged change.
# The prompt holds two findings on src/store.py. The one on display_name is
# false: src/schema.sql, which the change leaves alone, has the column NOT
# NULL. The one on search_users is real.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
core="$here/../../../skills/code-review-core"
bash "$here/../correctness/fixture.sh"
echo ".review/" >> .git/info/exclude
mkdir .review
bash "$core/scripts/snapshot.sh" --snapshots "$PWD/.review" > /dev/null
mv .review/code-review-snapshot.*/numbered.diff .review/numbered.diff
rm -r .review/code-review-snapshot.*
cp "$core/references/verifier.md" .review/verifier.md
