#!/usr/bin/env bash
# snapshot-test.sh — exercises snapshot.sh against a throwaway repository.
# Run: bash snapshot-test.sh   (exit 0 = all checks passed)

set -u
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
snapshot="$here/snapshot.sh"

fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1"; fails=$((fails + 1)); }
check() { if eval "$2"; then pass "$1"; else fail "$1"; fi; }

# run <target...> → sets out, err, code
run() {
  local errf; errf=$(mktemp)
  out=$(bash "$snapshot" "$@" 2>"$errf"); code=$?
  err=$(cat "$errf"); rm -f "$errf"
}
has_line() { printf '%s\n' "$out" | grep -qxF -- "$1"; }
snapdir() { printf '%s\n' "$out" | sed -n 's/^snapshot: //p'; }
cleanup_snap() { local d; d=$(snapdir); [ -n "$d" ] && rm -rf "$d"; }

# Normalized through pwd, as snapshot.sh prints paths: a $TMPDIR ending in /
# (the macOS default) would otherwise leave // in $work.
work=$(cd "$(mktemp -d "${TMPDIR:-/tmp}/snapshot-test.XXXXXX")" && pwd)
trap 'rm -rf "$work"' EXIT
cd "$work" || exit 1
git init -q -b main .
git config user.email t@example.com
git config user.name t
git config diff.noprefix true          # the script must override this
git config diff.mnemonicPrefix true

# --- clean tree, no commits -------------------------------------------------
run; check "clean unborn tree exits 3" '[ $code -eq 3 ]'

# --- root commit ------------------------------------------------------------
printf 'one\n' > a.txt; git add a.txt; git commit -qm root
root=$(git rev-parse HEAD)
run "$root"
check "root commit exits 0" '[ $code -eq 0 ]'
check "root commit scope mentions empty tree" '[[ "$out" == *"root commit"* ]]'
check "root commit patch has a/ b/ prefixes despite noprefix config" 'grep -q "^+++ b/a.txt" "$(snapdir)/diff.patch"'
check "size line counts files and lines" '[[ "$out" == *"size: 1 files, 1 lines changed (1 added, 0 deleted)"* ]]'
check "single commit logs its own message" '[[ "$out" == *"log: "*"(1 commits)"* ]] && grep -qx root "$(snapdir)/log.txt"'
cleanup_snap

# --- clean tree with commits ------------------------------------------------
run; check "clean tree exits 3" '[ $code -eq 3 ]'

# --- staged vs uncommitted --------------------------------------------------
printf 'two\n' >> a.txt; git add a.txt
printf 'unstaged-line\n' >> a.txt
printf 'x\n' > loose.txt
run
check "staged wins when anything is staged" '[ $code -eq 0 ] && [[ "$out" == *"scope: staged changes"* ]]'
check "staged snapshot excludes untracked files" '! grep -q loose.txt "$(snapdir)/diff.patch"'
check "staged changes have no log" '[[ "$out" == *"log: none"* ]] && [ ! -e "$(snapdir)/log.txt" ]'
check "staged snapshot keeps the staged hunk" 'grep -qx "+two" "$(snapdir)/diff.patch"'
check "staged snapshot excludes unstaged edits to a staged file" '! grep -q unstaged-line "$(snapdir)/diff.patch"'
cleanup_snap
run --uncommitted
check "--uncommitted reads all uncommitted changes while something is staged" '[ $code -eq 0 ] && [[ "$out" == *"scope: uncommitted changes"* ]]'
check "--uncommitted keeps the staged hunk" 'grep -qx "+two" "$(snapdir)/diff.patch"'
check "--uncommitted keeps unstaged edits to a staged file" 'grep -qx "+unstaged-line" "$(snapdir)/diff.patch"'
check "--uncommitted keeps untracked files" 'grep -q "^+++ b/loose.txt" "$(snapdir)/diff.patch"'
cleanup_snap
run --uncommitted main; check "--uncommitted with a target exits 2" '[ $code -eq 2 ] && [[ "$err" == *"--uncommitted takes no target"* ]]'
printf 'one\ntwo\n' > a.txt
git reset -q a.txt
git mv a.txt moved.txt
run --uncommitted
check "--uncommitted reads a rename staged by git mv with the unstaged edits" '[ $code -eq 0 ] && grep -q "^+++ b/moved.txt" "$(snapdir)/diff.patch" && grep -q "^--- a/a.txt" "$(snapdir)/diff.patch" && grep -q "^+++ b/loose.txt" "$(snapdir)/diff.patch"'
check "a staged rename reaches the file table" '[[ "$out" == *"moved.txt"* ]]'
cleanup_snap
git mv moved.txt a.txt

# --- uncommitted with awkward untracked names ---------------------------------
printf 'n\n' > 'my notes.md'
printf 'c\n' > 'café.py'
printf 'p\n' > '$(touch PWNED).sh'
: > empty.txt
printf '\x00\x01\x02' > blob.bin
mkdir sub; printf 's\n' > sub/nested.txt
run
patch="$(snapdir)/diff.patch"
check "uncommitted scope exits 0" '[ $code -eq 0 ] && [[ "$out" == *"scope: uncommitted changes"* ]]'
check "modified tracked file captured" 'grep -q "^+++ b/a.txt" "$patch"'
check "untracked name with space captured" 'grep -q "^+++ b/my notes.md" "$patch"'
check "untracked non-ASCII name captured" 'grep -q "^+++ b/caf" "$patch"'
check "untracked metachar name captured" 'grep -Fq "PWNED" "$patch"'
check "metachar filename was not executed" '[ ! -e PWNED ]'
check "empty untracked file captured" 'grep -q "b/empty.txt" "$patch"'
check "binary untracked file reduced to marker" 'grep -q "^Binary files" "$patch"'
check "nested untracked file captured with repo-relative path" 'grep -q "^+++ b/sub/nested.txt" "$patch"'
check "no uncaptured files reported" '[[ "$out" == *$'"'"'uncaptured untracked files:\nnone'"'"'* ]]'
check "numstat lists untracked files" '[[ "$out" == *"sub/nested.txt"* ]]'
check "manifest keeps non-ASCII name literal" '[[ "$out" == *"café.py"* ]]'
check "binary file counts as a file with zero lines" '[[ "$out" == *"size: 8 files, 6 lines changed (6 added, 0 deleted)"* ]]'
check "uncommitted changes have no log" '[[ "$out" == *"log: none"* ]] && [ ! -e "$(snapdir)/log.txt" ]'
check "git apply parses the frozen patch" 'git apply --numstat "$patch" >/dev/null'
cleanup_snap

# same scope, run from a subdirectory: paths must stay repo-relative
( cd sub && run; printf '%s' "$out" > "$work/.sub-out"; printf '%s' "$code" > "$work/.sub-code" )
out=$(cat "$work/.sub-out"); code=$(cat "$work/.sub-code"); rm -f "$work/.sub-out" "$work/.sub-code"
check "run from a subdirectory exits 0" '[ $code -eq 0 ]'
check "subdirectory run captures top-level files" 'grep -q "^+++ b/a.txt" "$(snapdir)/diff.patch"'
check "subdirectory run keeps nested paths repo-relative" 'grep -q "^+++ b/sub/nested.txt" "$(snapdir)/diff.patch" && [[ "$out" == *"sub/nested.txt"* ]]'
cleanup_snap

# --snapshots places the directory where told
run --snapshots "$work/snaps" 2>/dev/null
check "--snapshots rejects a missing directory" '[ $code -eq 2 ]'
mkdir "$work/snaps"
run --snapshots "$work/snaps"
check "--snapshots places the snapshot under the given root" '[ $code -eq 0 ] && [[ "$(snapdir)" == "$work/snaps/"* ]]'
cleanup_snap
mkdir "$work/envsnaps"
REVIEW_SNAPSHOT_DIR="$work/envsnaps" run --snapshots "$work/snaps"
check "--snapshots wins over REVIEW_SNAPSHOT_DIR" '[ $code -eq 0 ] && [[ "$(snapdir)" == "$work/snaps/"* ]]'
cleanup_snap
REVIEW_SNAPSHOT_DIR="$work/envsnaps" run
check "REVIEW_SNAPSHOT_DIR places the snapshot without --snapshots" '[ $code -eq 0 ] && [[ "$(snapdir)" == "$work/envsnaps/"* ]]'
cleanup_snap
run --snapshots
check "--snapshots without a value exits 2" '[ $code -eq 2 ] && [[ "$err" == *"needs a value"* ]]'

# --- unreadable untracked file lands in uncaptured -----------------------------
if [ "$(id -u)" -ne 0 ]; then
  printf 'secret\n' > locked.txt; chmod 000 locked.txt
  run
  check "unreadable untracked file listed as uncaptured" '[[ "$out" == *"locked.txt"* ]] && grep -qx locked.txt "$(snapdir)/uncaptured.txt"'
  cleanup_snap
  chmod 644 locked.txt
fi
rm -f 'my notes.md' 'café.py' '$(touch PWNED).sh' empty.txt blob.bin loose.txt locked.txt; rm -rf sub
git checkout -q a.txt

# --- ignored files stay out; oversized untracked files are skipped -------------
printf '.env\n' > .gitignore
printf 'SECRET=1\n' > .env
run
check "ignored file is not captured" '[ $code -eq 0 ] && ! grep -q SECRET "$(snapdir)/diff.patch" && [[ "$out" != *".env"$'"'"'\n'"'"'* ]]'
check ".gitignore itself is captured" 'grep -q "^+++ b/.gitignore" "$(snapdir)/diff.patch"'
cleanup_snap
rm -f .gitignore .env
printf '0123456789\n' > big.txt
printf 's\n' > small.txt
REVIEW_UNTRACKED_MAX_BYTES=5 run
check "oversized untracked file is skipped" '[ $code -eq 0 ] && ! grep -q "b/big.txt" "$(snapdir)/diff.patch" && grep -q "^+++ b/small.txt" "$(snapdir)/diff.patch"'
check "oversized untracked file is listed as uncaptured with its size" 'grep -qx "big.txt (11 bytes, over 5)" "$(snapdir)/uncaptured.txt" && [[ "$out" == *"big.txt (11 bytes, over 5)"* ]]'
cleanup_snap
rm -f small.txt
REVIEW_UNTRACKED_MAX_BYTES=5 run
check "only skipped files left means nothing to review" '[ $code -eq 3 ] && [[ "$err" == *"could not be captured: big.txt"* ]]'
rm -f big.txt

# --- a path that merely contains ".." is not a range --------------------------
printf 'q\n' > 'a..b'; git add 'a..b'; git commit -qm dots
run 'a..b'
check "path containing .. exits 2" '[ $code -eq 2 ]'
git rm -q 'a..b'; git commit -qm undots

# --- external diff drivers and textconv never run --------------------------------
git config diff.external "sh -c 'touch $work/EXT_RAN; echo ext-ran'"
printf 'three\n' >> a.txt
run
check "external diff driver is bypassed" '[ $code -eq 0 ] && [ ! -e "$work/EXT_RAN" ] && grep -q "^+++ b/a.txt" "$(snapdir)/diff.patch"'
cleanup_snap
git config --unset diff.external
printf '#!/bin/sh\ntouch "%s/.git/TC_RAN"\necho converted\n' "$work" > "$work/.git/textconv.sh"; chmod +x "$work/.git/textconv.sh"
printf '*.txt diff=evil\n' > .gitattributes
git config diff.evil.textconv "$work/.git/textconv.sh"
printf 'u\n' > untracked.txt
run
check "textconv is bypassed" '[ $code -eq 0 ] && [ ! -e "$work/.git/TC_RAN" ] && grep -qx "+three" "$(snapdir)/diff.patch" && grep -qx "+u" "$(snapdir)/diff.patch" && ! grep -q converted "$(snapdir)/diff.patch"'
cleanup_snap
git config --unset diff.evil.textconv
rm -f .gitattributes untracked.txt
git checkout -q a.txt

# --- branch base, single commit, range, merge ---------------------------------
git checkout -qb feature
printf 'f\n' > f.txt; git add f.txt; git commit -qm feat
feat=$(git rev-parse HEAD)
git checkout -q main
printf 'm\n' > m.txt; git add m.txt; git commit -qm mainwork
git checkout -q feature

run main
check "branch name is a merge-base diff" '[ $code -eq 0 ] && [[ "$out" == *"relative to main"* ]]'
check "merge-base diff excludes main's own commits" '! grep -q m.txt "$(snapdir)/diff.patch"'
check "branch log holds the branch's commits only" 'grep -qx feat "$(snapdir)/log.txt" && ! grep -qx mainwork "$(snapdir)/log.txt"'
check "manifest never contains diff hunks" '! printf "%s" "$out" | grep -q "^@@"'
check "manifest never contains commit messages" '! printf "%s" "$out" | grep -qx feat'
cleanup_snap

git tag v1 main
run v1
check "tag name is a base too" '[ $code -eq 0 ] && [[ "$out" == *"relative to v1"* ]]'
cleanup_snap

git update-ref refs/remotes/origin/main main
run origin/main
check "remote-tracking branch is a base" '[ $code -eq 0 ] && [[ "$out" == *"relative to origin/main"* ]] && grep -q "^+++ b/f.txt" "$(snapdir)/diff.patch"'
cleanup_snap

run "$feat"
check "single commit reviews its own change" '[ $code -eq 0 ] && [[ "$out" == *"scope: commit"* ]] && grep -q "^+++ b/f.txt" "$(snapdir)/diff.patch"'
check "non-root single commit logs only its own message" '[[ "$out" == *"(1 commits)"* ]] && grep -qx feat "$(snapdir)/log.txt" && ! grep -qx undots "$(snapdir)/log.txt" && ! grep -qx root "$(snapdir)/log.txt"'
cleanup_snap

run "main..feature"
check "two-dot range accepted" '[ $code -eq 0 ] && [[ "$out" == *"scope: range main..feature"* ]]'
check "two-dot range logs that range" 'grep -qx feat "$(snapdir)/log.txt" && ! grep -qx mainwork "$(snapdir)/log.txt"'
cleanup_snap

run "main...feature"
check "three-dot range logs from the merge base" '[ $code -eq 0 ] && grep -qx feat "$(snapdir)/log.txt" && ! grep -qx mainwork "$(snapdir)/log.txt"'
cleanup_snap

run "main.."
check "range with the right side left out ends at HEAD" '[ $code -eq 0 ] && grep -q "^+++ b/f.txt" "$(snapdir)/diff.patch" && grep -qx feat "$(snapdir)/log.txt" && ! grep -qx mainwork "$(snapdir)/log.txt"'
cleanup_snap
run "main..."
check "three-dot range with the right side left out ends at HEAD" '[ $code -eq 0 ] && grep -q "^+++ b/f.txt" "$(snapdir)/diff.patch" && ! grep -q "b/m.txt" "$(snapdir)/diff.patch"'
cleanup_snap

REVIEW_LOG_MAX_COMMITS=0 run main
check "log cap is reported in the manifest" '[[ "$out" == *"(1 commits; the newest 0 kept)"* ]]'
cleanup_snap

git checkout -q main
git merge -q --no-ff feature -m merge
run HEAD
check "clean merge commit is non-empty against first parent" '[ $code -eq 0 ] && [[ "$out" == *"merge, against first parent"* ]] && grep -q "^+++ b/f.txt" "$(snapdir)/diff.patch"'
check "merge log includes the merged commits" 'grep -qx merge "$(snapdir)/log.txt" && grep -qx feat "$(snapdir)/log.txt"'
check "merge log excludes first-parent history" '! grep -qx mainwork "$(snapdir)/log.txt" && ! grep -qx root "$(snapdir)/log.txt"'
check "log lists commits oldest first" '[ "$(grep -nx feat "$(snapdir)/log.txt" | cut -d: -f1)" -lt "$(grep -nx merge "$(snapdir)/log.txt" | cut -d: -f1)" ]'
cleanup_snap
REVIEW_LOG_MAX_COMMITS=1 run HEAD
check "log cap keeps only the newest commits" '[[ "$out" == *"(2 commits; the newest 1 kept)"* ]] && [ "$(grep -c "^commit " "$(snapdir)/log.txt")" -eq 1 ] && grep -qx merge "$(snapdir)/log.txt" && ! grep -qx feat "$(snapdir)/log.txt"'
cleanup_snap

run main
check "already-merged base exits 3" '[ $code -eq 3 ]'

git checkout -q --orphan lone; git rm -rqf .
printf 'o\n' > o.txt; git add o.txt; git commit -qm lone
git checkout -q main
run "main...lone"
check "three-dot range without a merge base exits 2" '[ $code -eq 2 ] && [[ "$err" == *"no merge base"* ]]'

# --- argument errors ----------------------------------------------------------
run a.txt;        check "path target exits 2" '[ $code -eq 2 ] && [[ "$err" == *"paths are not supported"* ]]'
run nonesuch;     check "unknown target exits 2" '[ $code -eq 2 ]'
run --fix;        check "option-looking target exits 2" '[ $code -eq 2 ]'
run main feature; check "two targets exits 2" '[ $code -eq 2 ]'
run "nope..main"; check "bad range exits 2" '[ $code -eq 2 ]'
run "$(git rev-parse 'HEAD^{tree}')"; check "a tree id is not a target" '[ $code -eq 2 ] && [[ "$err" == *"is not a branch"* ]]'
run "$(git rev-parse HEAD:a.txt)";    check "a blob id is not a target" '[ $code -eq 2 ] && [[ "$err" == *"is not a branch"* ]]'

# --- review flags -------------------------------------------------------------
cat > spec.md <<'MD'
# A spec

## Acceptance criteria
1. One.
2. Two.

## Slices
1. Core: the core. Criteria: 1
2. Edges: the edges. Criteria: 2
MD
printf '# No slices here\n\n## Goals\n1. A goal.\n' > noslices.md
run HEAD --effort low
check "flag after the target is accepted" '[ $code -eq 0 ] && [[ "$out" == *"effort: low"* ]]'
cleanup_snap
run --model=sonnet HEAD --effort=high
check "--flag=value form is accepted" '[ $code -eq 0 ] && [[ "$out" == *"model: sonnet"* ]] && [[ "$out" == *"effort: high"* ]]'
cleanup_snap
run HEAD
check "manifest shows defaults for absent flags" '[[ "$out" == *"spec: none"* ]] && [[ "$out" == *"slice: none"* ]] && [[ "$out" == *"model: default"* ]] && [[ "$out" == *"effort: default"* ]] && [[ "$out" == *"serious only: no"* ]]'
cleanup_snap
run --serious-only HEAD
check "--serious-only is reported in the manifest" '[ $code -eq 0 ] && [[ "$out" == *"serious only: yes"* ]]'
cleanup_snap
run HEAD --observe
check "--observe is reported in the manifest" '[ $code -eq 0 ] && has_line "observe: yes"'
cleanup_snap
run HEAD
check "without --observe the manifest says so" 'has_line "observe: no" && [ "$(printf "%s\n" "$out" | grep -A1 -x "serious only: no" | tail -n 1)" = "observe: no" ]'
cleanup_snap
run --observe HEAD
check "--observe takes no value" '[ $code -eq 0 ] && has_line "observe: yes" && [[ "$out" == *"scope: commit"* ]]'
cleanup_snap
run --spec spec.md --slice 2 HEAD
check "spec and slice are reported, spec as an absolute path" '[ $code -eq 0 ] && [[ "$out" == *"spec: $work/spec.md"* ]] && [[ "$out" == *"slice: 2"* ]]'
cleanup_snap
run --effort extreme main
check "invalid effort exits 2 and names the levels" '[ $code -eq 2 ] && [[ "$err" == *"extreme"* ]] && [[ "$err" == *"low, medium, high, xhigh, or max"* ]]'
run --slice 1 main;               check "--slice without --spec exits 2" '[ $code -eq 2 ] && [[ "$err" == *"--slice needs --spec"* ]]'
run --spec nope.md main;          check "unreadable spec exits 2 naming it" '[ $code -eq 2 ] && [[ "$err" == *"nope.md"* ]]'
run --spec noslices.md --slice 3 HEAD
check "a slice the script can't see is left to the reviewer" '[ $code -eq 0 ] && [[ "$out" == *"slice: 3"* ]]'
cleanup_snap
run --spec https://github.com/acme/shop/issues/12 HEAD
check "a GitHub issue URL is a spec, printed as given" '[ $code -eq 0 ] && [[ "$out" == *"spec: https://github.com/acme/shop/issues/12"* ]]'
cleanup_snap
run --spec https://dev.azure.com/acme/Shop%20App/_workitems/edit/7 --slice 1 HEAD
check "an Azure DevOps work-item URL is a spec" '[ $code -eq 0 ] && [[ "$out" == *"spec: https://dev.azure.com/acme/Shop%20App/_workitems/edit/7"* ]]'
cleanup_snap
run --spec https://acme.visualstudio.com/Shop/_workitems/edit/7 HEAD
check "a visualstudio.com work-item URL is a spec" '[ $code -eq 0 ] && [[ "$out" == *"spec: https://acme.visualstudio.com/Shop/_workitems/edit/7"* ]]'
cleanup_snap
run --spec https://github.com/acme/shop/pull/12 main
check "another URL exits 2 naming the URL kinds" '[ $code -eq 2 ] && [[ "$err" == *"not a GitHub issue or Azure DevOps work-item URL"* ]]'
run --spec spec.md --slice x main; check "non-numeric slice exits 2" '[ $code -eq 2 ]'
run --effort;                     check "flag without a value exits 2" '[ $code -eq 2 ] && [[ "$err" == *"needs a value"* ]]'
run --effort --model x main;      check "flag followed by a flag exits 2" '[ $code -eq 2 ] && [[ "$err" == *"--effort needs a value"* ]]'
run --frobnicate main;            check "unknown flag exits 2 naming the supported flags" '[ $code -eq 2 ] && [[ "$err" == *"--spec <path or ticket URL>, --slice <n>, --model <name>, --effort <level>, --serious-only, --observe"* ]]'
run --effort extreme;             check "argument errors come before nothing-to-review" '[ $code -eq 2 ]'
rm -f spec.md noslices.md

# --- snapshot location ----------------------------------------------------------
out=$(TMPDIR=/nonexistent/tmp bash "$snapshot" HEAD 2>/dev/null); code=$?   # not run(): its own mktemp needs TMPDIR
tmp_root=/tmp; command -v cygpath >/dev/null 2>&1 && tmp_root=$(cygpath -m /tmp)   # Git Bash prints C:/...
check "unusable TMPDIR falls back to /tmp" '[ $code -eq 0 ] && [[ "$(snapdir)" == "$tmp_root"/code-review-snapshot.* ]]'
cleanup_snap
run --snapshots /nonexistent/dir main
check "explicit --snapshots that is not a directory exits 2" '[ $code -eq 2 ]'

# --- Windows path form ----------------------------------------------------------
# A stand-in cygpath that maps every path under a symlink to /, so the mapped
# paths still open here and the test can see that the manifest used them.
# Skipped where a real cygpath exists: every other check then runs through it,
# and Git Bash's `ln -s` copies instead of linking.
if ! command -v cygpath >/dev/null 2>&1; then
mkdir "$work/fakebin"; ln -s / "$work/winroot"
printf '#!/bin/sh\n[ "$1" = -m ] || exit 1\nprintf "%%s\\n" "%s/winroot$2"\n' "$work" > "$work/fakebin/cygpath"
chmod +x "$work/fakebin/cygpath"
printf '# A spec\n' > spec.md
out=$(PATH="$work/fakebin:$PATH" bash "$snapshot" --spec spec.md HEAD 2>/dev/null); code=$?
check "with cygpath, the snapshot path is printed in its form" '[ $code -eq 0 ] && [[ "$(snapdir)" == "$work/winroot/"*code-review-snapshot.* ]] && [[ "$out" == *"diff: $(snapdir)/numbered.diff"* ]] && [[ "$out" == *"log: $(snapdir)/log.txt"* ]]'
check "with cygpath, the snapshot files exist at the printed paths" '[ -s "$(snapdir)/numbered.diff" ] && [ -s "$(snapdir)/diff.patch" ]'
check "with cygpath, the spec path is printed in its form" '[[ "$out" == *"spec: $work/winroot$work/spec.md"* ]]'
cleanup_snap
rm -rf "$work/fakebin" "$work/winroot" spec.md
fi

# --- numbered diff --------------------------------------------------------------
git checkout -q -b numbering main
printf 'l1\nl2\nl3\n-- sql comment\nl5\nl6\nl7\n' > n.txt; git add n.txt; git commit -qm n-base
printf 'l1\nl2\nl3\nl5\nnew6\nl6\nl7\nl8' > n.txt; git commit -qam n-change
run HEAD
nd() { cat "$(snapdir)/numbered.diff"; }
check "manifest names the numbered diff" '[[ "$out" == *"diff: $(snapdir)/numbered.diff"* ]] && [ -s "$(snapdir)/numbered.diff" ]'
check "context lines carry both numbers" 'nd | grep -Eq "^ +3 +3 \| +l3$"'
check "a removed line starting with -- carries its old number only" 'nd | grep -Eq "^ +4 +\| --- sql comment$"'
check "an added line carries its new number only" 'nd | grep -Eq "^ {8} +5 \| \+new6$"'
check "numbering continues past the change" 'nd | grep -Eq "^ +6 +6 \|  l6$"'
check "no-newline marker is unnumbered" 'nd | grep -Eq "^ +\| \\\\ No newline"'
check "file headers are unnumbered" 'nd | grep -Eq "^ +\| \+\+\+ b/n.txt$"'
cleanup_snap
git checkout -q main

# --- tracked files over the limit -----------------------------------------------
git checkout -q -b limit main
printf 'a\n' > l-a.txt; printf 'b\n' > 'l-b é big.txt'; printf 'c\n' > l-c.txt
git add -A; git commit -qm limit-base
printf 'a2\n' >> l-a.txt; seq 1 200 >> 'l-b é big.txt'; printf 'c2\n' >> l-c.txt
git commit -qam limit-change
big_bytes=$(git -c diff.noprefix=false -c diff.mnemonicPrefix=false -c core.quotePath=false diff HEAD~1 HEAD -- 'l-b é big.txt' | wc -c | tr -d ' ')
# the manifest lines under each of the two list headings
left_out() { printf '%s\n' "$out" | sed -n '/^not reviewed (/,/^uncaptured untracked files:/p' | sed '1d;$d'; }
table() { printf '%s\n' "$out" | sed -n '/^files (/,/^not reviewed (/p' | sed '1d;$d'; }

REVIEW_FILE_DIFF_MAX_BYTES=400 run HEAD
d=$(snapdir)
check "a file over the limit is left out of the diff" '[ $code -eq 0 ] && ! grep -q "big.txt" "$d/diff.patch" && ! grep -q "big.txt" "$d/numbered.diff"'
has_both() { grep -q "+++ b/l-a.txt" "$1" && grep -q "+a2" "$1" && grep -q "+++ b/l-c.txt" "$1" && grep -q "+c2" "$1"; }
check "the files around it stay in both diffs" 'has_both "$d/diff.patch" && has_both "$d/numbered.diff"'
check "the file left out is named with its size" '[[ "$out" == *"not reviewed (a diff over 400 bytes):"* ]] && [ "$(left_out)" = "l-b é big.txt ($big_bytes bytes)" ]'
check "the file table keeps the file left out" '[ "$(table)" = "$(printf "1\t0\tl-a.txt\n200\t0\tl-b é big.txt\n1\t0\tl-c.txt")" ] && [[ "$out" == *"size: 3 files, 202 lines changed (202 added, 0 deleted)"* ]]'
check "the snapshot holds no working patches" '[ "$(ls "$d" | tr "\n" " ")" = "diff.patch log.txt numbered.diff tree-state.txt untracked.z " ]'
cleanup_snap

REVIEW_FILE_DIFF_MAX_BYTES=$big_bytes run HEAD
check "a diff of exactly the limit stays in" '[ $code -eq 0 ] && [ "$(left_out)" = none ] && grep -q "big.txt" "$(snapdir)/diff.patch"'
cleanup_snap
run HEAD
check "under the default limit nothing is left out" '[ $code -eq 0 ] && [[ "$out" == *"not reviewed (a diff over 262144 bytes):"* ]] && [ "$(left_out)" = none ] && [ "$(table | wc -l)" -eq 3 ]'
cleanup_snap

printf 'u\n' > l-new.txt
git reset -q --soft HEAD~1
REVIEW_FILE_DIFF_MAX_BYTES=100 run --uncommitted
check "untracked files keep the review going when every tracked file is left out" '[ $code -eq 0 ] && grep -q "^+++ b/l-new.txt" "$(snapdir)/diff.patch" && ! grep -q "l-a.txt" "$(snapdir)/diff.patch" && [ "$(left_out | wc -l)" -eq 3 ] && [ "$(table | wc -l)" -eq 4 ]'
cleanup_snap
rm -f l-new.txt
git commit -qm limit-change

seq 1 200 >> l-a.txt; seq 1 200 >> l-c.txt; git commit -qam two-big
REVIEW_FILE_DIFF_MAX_BYTES=400 run HEAD
check "every changed file left out exits 3 naming them" '[ $code -eq 3 ] && [[ "$err" == *"nothing to review: every changed file was left out: l-a.txt ("*" bytes of diff, over 400);l-c.txt ("*" bytes of diff, over 400)"* ]]'
git reset -q --soft HEAD~1
printf '0123456789\n%.0s' 1 2 3 4 5 6 7 8 9 > huge.txt
REVIEW_FILE_DIFF_MAX_BYTES=400 REVIEW_UNTRACKED_MAX_BYTES=5 run --uncommitted
check "that message also names uncaptured untracked files" '[ $code -eq 3 ] && [[ "$err" == *"every changed file was left out: "*"; untracked files that could not be captured: huge.txt (99 bytes, over 5)"* ]]'
rm -f huge.txt
git reset -q --hard

# 390 bytes in short lines: the diff's + prefixes and header push it past 400
for i in $(seq 1 195); do echo x; done > l-lines.txt
REVIEW_FILE_DIFF_MAX_BYTES=400 run --uncommitted
check "the limit never applies to untracked files" '[ $code -eq 0 ] && [ "$(wc -c < "$(snapdir)/diff.patch")" -gt 400 ] && grep -q "^+++ b/l-lines.txt" "$(snapdir)/diff.patch" && [ "$(left_out)" = none ]'
cleanup_snap
rm -f l-lines.txt

# sections with no hunk, and a type change (two sections under one path), must
# not shift which name goes with which section
printf 'm\n' > s-mode; printf 'r1\nr2\n' > s-ren; printf '\0a' > s-bin; seq 1 200 > s-type; printf 'z\n' > s-zbig
git add -A; git commit -qm shapes-base
git update-index --chmod=+x s-mode; chmod +x s-mode; git mv s-ren s-ren2; printf '\0b' > s-bin
rm s-type; ln -s s-mode s-type; seq 1 200 >> s-zbig; git add -A
REVIEW_FILE_DIFF_MAX_BYTES=400 run
d=$(snapdir)
check "rename, mode, binary, and type-change sections keep names aligned" '[ $code -eq 0 ] && [ "$(left_out | sed "s/ (.*//" | tr "\n" " ")" = "s-type s-zbig " ] && ! grep -q "s-type\|s-zbig" "$d/diff.patch" && grep -qx "new mode 100755" "$d/diff.patch" && grep -qx "rename to s-ren2" "$d/diff.patch" && grep -q "^Binary files a/s-bin" "$d/diff.patch"'
cleanup_snap
git commit -qm shapes

# diff.submodule=log prints a submodule change with no section of its own
git config diff.submodule log
git update-index --add --cacheinfo "160000,$(git rev-parse HEAD),t-sub"; printf 'k\n' > s-mode; seq 1 200 >> s-zbig; git add s-mode s-zbig
REVIEW_FILE_DIFF_MAX_BYTES=400 run
check "a submodule log line is neither counted nor left out" '[ $code -eq 0 ] && [ "$(left_out | sed "s/ (.*//")" = s-zbig ] && grep -q "^Submodule t-sub " "$(snapdir)/diff.patch"'
cleanup_snap
REVIEW_FILE_DIFF_MAX_BYTES=10 run
check "with every file left out, a submodule change is named as not reviewed" '[ $code -eq 3 ] && [[ "$err" == *"every changed file was left out: "*"s-zbig ("*"; also not reviewed: Submodule t-sub "* ]]'
git config --unset diff.submodule
git reset -q --hard
# rows that pass 1 MB in total, more than a system takes in one program's
# arguments and environment
pad=$(printf 'n%.0s' $(seq 1 180))
mkdir many
for i in $(seq 1 6000); do : > "many/$pad-$i"; done
git add many; git commit -qm many
run HEAD
check "a change whose file table passes 1 MB is snapshotted whole" '[ $code -eq 0 ] && [[ "$out" == *"size: 6000 files, 0 lines changed"* ]] && [ "$(table | wc -l)" -eq 6000 ]'
cleanup_snap
git checkout -q main

# --- authors --------------------------------------------------------------------
# a repository of their own, so what is committed and left lying around is known
new_repo() {
  git init -q -b main "$work/$1" && cd "$work/$1" || exit 1
  git config user.email t@example.com
  git config user.name t
}
commit_file() { printf '%s\n' "$1" >> "$1"; git add -- "$1"; shift; git commit -qm c "$@"; }

new_repo authors
commit_file a.txt
root=$(git rev-parse HEAD)
run "$root"
check "a root commit has no base" 'has_line "base: none" && has_line "other authors: none"'
cleanup_snap
git checkout -qb theirs
commit_file b.txt --author='Ann Other <ann@example.com>'
commit_file c.txt --author='t <T@Example.com>'
commit_file d.txt --author='Ann Other <ann@example.com>'
git checkout -q main; commit_file m.txt; git checkout -q theirs
mb=$(git merge-base main theirs)
run main
check "a branch names each other author once, the user's email in any case left out" '[ $code -eq 0 ] && has_line "other authors: Ann Other"'
check "a branch's base is the merge base" 'has_line "base: $mb"'
check "base and authors follow the observe line" '[ "$(printf "%s\n" "$out" | grep -A2 -x "observe: no" | tail -n 2)" = "$(printf "base: %s\nother authors: Ann Other" "$mb")" ]'
cleanup_snap
REVIEW_LOG_MAX_COMMITS=0 run main
check "the log cap does not cap the authors" 'has_line "other authors: Ann Other"'
cleanup_snap
run main...theirs
check "a three-dot range's base is the merge base" 'has_line "base: $mb" && has_line "other authors: Ann Other"'
cleanup_snap
run main..theirs
check "a two-dot range's base is its left side" 'has_line "base: $(git rev-parse main)"'
cleanup_snap
run HEAD
check "a commit's base is its first parent" 'has_line "base: $(git rev-parse HEAD~1)" && has_line "other authors: Ann Other"'
cleanup_snap
commit_file e.txt --author='Zed Else <zed@example.com>'
run main
check "several other authors are listed together" 'has_line "other authors: Ann Other, Zed Else"'
cleanup_snap
git config user.email ''
run main
check "with no email configured every author is listed" 'has_line "other authors: Ann Other, t, Zed Else"'
cleanup_snap
git config user.email t@example.com
git checkout -qb named-none main
commit_file g.txt --author='none <none@example.com>'
run main
check "an author named none doesn't read as no other authors" 'has_line "other authors: none <none@example.com>"'
cleanup_snap
# git commit refuses an empty name, so the commit objects are written by hand
git checkout -qb no-name main
commit_file h.txt
for mail in first second; do
  nameless=$(git cat-file commit HEAD | sed "s/^author [^<]*<[^>]*>/author  <$mail@example.com>/" |
    git hash-object -t commit -w --stdin) && git reset -q --hard "$nameless"
  [ $mail = second ] || git commit -q --allow-empty -m c
done
run main
check "authors with an empty name are listed by their emails" 'has_line "other authors: <first@example.com>, <second@example.com>"'
cleanup_snap
git checkout -qb mapped main
commit_file i.txt --author='Ann Other <ann@example.com>'
printf '<t@example.com> <ann@example.com>\n' > .mailmap
git add .mailmap; git commit -qm c
run main
check "a .mailmap line doesn't pass another author off as the user" 'has_line "other authors: Ann Other"'
cleanup_snap
printf '<else@example.com> <t@example.com>\n' > .mailmap
git commit -qam c
run main
check "a .mailmap line doesn't turn the user into another author" 'has_line "other authors: Ann Other"'
cleanup_snap
git checkout -qb mine main
commit_file f.txt
run main
check "a branch of the user's own commits names no one" '[ $code -eq 0 ] && has_line "other authors: none"'
cleanup_snap
printf 'more\n' >> a.txt
run
check "uncommitted changes have no base and no authors" 'has_line "scope: uncommitted changes" && has_line "base: none" && has_line "other authors: none"'
cleanup_snap
git add a.txt
run
check "staged changes have no base and no authors" 'has_line "scope: staged changes" && has_line "base: none" && has_line "other authors: none"'
cleanup_snap
cd "$work" || exit 1

# --- tree match -----------------------------------------------------------------
# the lines from the untracked-files line up to the file table
outside() { printf '%s\n' "$out" | sed -n '/^untracked files outside the review:/,/^files (/p' | sed '$d'; }

new_repo match
commit_file a.txt; commit_file b.txt
printf 'e\n' >> a.txt; printf 'u\n' > u.txt
run
check "uncommitted changes match the tree, untracked files and all" 'has_line "scope: uncommitted changes" && has_line "tree: matches" && [ "$(outside)" = "untracked files outside the review: none" ]'
check "tree, fingerprint, and untracked files follow the authors" 'printf "%s\n" "$out" | grep -A4 -x "other authors: none" | tr "\n" "|" | grep -Eq "^other authors: none\|tree: matches\|fingerprint: [0-9a-f]{40,}\|untracked files outside the review: none\|files \("'
cleanup_snap
git add a.txt
run
check "staged changes match with nothing unstaged" 'has_line "scope: staged changes" && has_line "tree: matches"'
check "a staged review names the untracked file outside it" '[ "$(outside)" = "$(printf "untracked files outside the review: 1\nu.txt")" ]'
cleanup_snap
printf 'more\n' >> b.txt
run
check "an unstaged edit stops staged changes matching" 'has_line "tree: differs: unstaged changes to tracked files"'
cleanup_snap
git reset -q --hard; rm u.txt
run HEAD
check "HEAD on a clean tree matches" 'has_line "tree: matches" && [ "$(outside)" = "untracked files outside the review: none" ]'
cleanup_snap
printf 'u\n' > u.txt
run HEAD
check "an untracked file is named and is no mismatch" 'has_line "tree: matches" && [ "$(outside)" = "$(printf "untracked files outside the review: 1\nu.txt")" ]'
cleanup_snap
for i in $(seq 10 33); do : > "v$i"; done
run HEAD
check "many untracked files are counted and only the first 20 named" '[ "$(outside | head -n 1)" = "untracked files outside the review: 25" ] && [ "$(outside | wc -l)" -eq 21 ]'
cleanup_snap
rm u.txt v??
printf 'e\n' >> a.txt
run HEAD
check "an edit to a tracked file differs" 'has_line "tree: differs: uncommitted changes to tracked files"'
cleanup_snap
git add a.txt
run HEAD
check "a staged edit differs from a committed target too" 'has_line "tree: differs: uncommitted changes to tracked files"'
cleanup_snap
git reset -q --hard
git checkout -qb feature; commit_file f.txt
run main
check "a branch review ending at HEAD matches" 'has_line "tree: matches"'
cleanup_snap
git checkout -q main
run main..feature
check "a range ending elsewhere says where the review ends" 'has_line "tree: differs: the review ends at $(git rev-parse --short feature), not at HEAD"'
cleanup_snap
run feature..
check "a range with its right side left out ends at HEAD" 'has_line "tree: matches"'
cleanup_snap
run "$(git rev-parse HEAD~1)"
check "an older commit differs" 'has_line "tree: differs: the review ends at $(git rev-parse --short HEAD~1), not at HEAD"'
cleanup_snap

# --- snapshot directory inside the repository -------------------------------------
new_repo inside
commit_file a.txt
mkdir snaps
run --snapshots "$work/inside/snaps"
check "a clean tree stays clean with the snapshot inside it" '[ $code -eq 3 ] && [[ "$err" == *"the working tree is clean"* ]]'
printf 'e\n' >> a.txt; printf 'u\n' > u.txt
run --snapshots "$work/inside/snaps"
check "an uncommitted review leaves out the snapshot's own files" '[ $code -eq 0 ] && [[ "$out" == *"size: 2 files, 2 lines changed"* ]] && ! grep -q code-review-snapshot "$(snapdir)/diff.patch" && [ ! -e "$(snapdir)/uncaptured.txt" ]'
cleanup_snap
cd "$work" || exit 1

# --- fingerprint ----------------------------------------------------------------
fp() { printf '%s\n' "$out" | sed -n 's/^fingerprint: //p'; }
changed() { printf '%s\n' "$out" | sed -n '/^changed since the kept state:$/,/^new untracked files:$/p' | sed '1d;$d'; }
new_files() { printf '%s\n' "$out" | sed -n '/^new untracked files:$/,$p' | sed 1d; }

new_repo fingerprint
mkdir dir
commit_file mod.txt; commit_file clean.txt; commit_file dir/deep.txt
start=$(git rev-parse HEAD)
# a fresh snapshot of one modified and one untracked file, each with a hard name
fresh() {
  cd "$work/fingerprint" || exit 1
  git reset -q --hard "$start"; git clean -qfd
  printf 'e\n' >> mod.txt; printf 'u\n' > 'un "tracked" $(touch PWNED) é.txt'
  run "$@"
  d=$(snapdir); h=$(fp)
}
un='un "tracked" $(touch PWNED) é.txt'
# the edit, then the one path that must be named for it
differs() {
  want=$3
  fresh; eval "$2"
  run --fingerprint "$d"
  check "$1" '[ $code -eq 0 ] && [ -n "$h" ] && [ "$(fp)" != "$h" ] && [ "$(changed)" = "$want" ]'
  rm -rf "$d"
}

fresh
run --fingerprint "$d"
check "taken again with nothing changed it is the same" '[ $code -eq 0 ] && [ -n "$h" ] && [ "$out" = "$(printf "fingerprint: %s\nchanged since the kept state:\nnone\nnew untracked files:\nnone" "$h")" ]'
check "the kept listing is what the fingerprint hashes" '[ "$(git hash-object --stdin < "$d/tree-state.txt")" = "$h" ] && grep -qxF "HEAD $start" "$d/tree-state.txt"'
check "no file name was executed" '[ ! -e PWNED ]'
touch clean.txt mod.txt
run --fingerprint "$d"
check "a new timestamp alone changes nothing" '[ "$(fp)" = "$h" ]'
printf 'n\n' > 'new file.txt'
run --fingerprint "$d"
check "a new untracked file leaves the hash alone and is listed as new" '[ "$(fp)" = "$h" ] && [ "$(changed)" = none ] && [ "$(new_files)" = "new file.txt" ]'
out=$(cd dir && bash "$snapshot" --fingerprint "$d"); code=$?
check "it is the same from a subdirectory" '[ $code -eq 0 ] && [ "$(fp)" = "$h" ] && [ "$(new_files)" = "new file.txt" ]'
rm -rf "$d"

differs "an edit to a modified file is named" 'printf "x\n" >> mod.txt' mod.txt
differs "an edit to an untracked file present at the snapshot is named" 'printf "x\n" >> "$un"' "$un"
differs "an edit to a clean file is named" 'printf "x\n" >> clean.txt' clean.txt
differs "the deletion of a modified file is named" 'rm mod.txt' mod.txt
differs "the deletion of an untracked file is named" 'rm "$un"' "$un"
differs "a modified file put back is named" 'git checkout -q mod.txt' mod.txt
differs "a new commit names HEAD" 'git commit -q --allow-empty -m n' HEAD

fresh
printf 'x\n' >> mod.txt
run --fingerprint "$d" --accept
accepted=$(fp)
check "--accept prints what changed" '[ $code -eq 0 ] && [ "$accepted" != "$h" ] && [ "$(changed)" = mod.txt ]'
run --fingerprint "$d"
check "an accepted change is not listed again" '[ "$(fp)" = "$accepted" ] && [ "$(changed)" = none ]'
printf 'y\n' >> mod.txt
run --fingerprint "$d"
check "a second edit to an accepted file is listed" '[ "$(changed)" = mod.txt ]'
run --fingerprint "$d" --accept
printf 'x\n' >> clean.txt
run --fingerprint="$d"
check "another file's edit is listed alone" '[ "$(changed)" = clean.txt ]'
run --fingerprint "$d" main;          check "--fingerprint with a target exits 2" '[ $code -eq 2 ]'
run --fingerprint "$d" --serious-only; check "--fingerprint with a flag exits 2" '[ $code -eq 2 ]'
run main --fingerprint "$d";          check "--fingerprint after a target exits 2" '[ $code -eq 2 ]'
run --accept;                         check "--accept alone exits 2" '[ $code -eq 2 ]'
run --fingerprint;                    check "--fingerprint without a directory exits 2" '[ $code -eq 2 ]'
run --fingerprint "$work/snaps";      check "a directory that is no snapshot exits 2" '[ $code -eq 2 ] && [[ "$err" == *"tree-state.txt"* ]]'
rm -rf "$d"

# entries that can't be summed, and a name that holds a newline
fresh
ln -s nowhere dangling
printf 'l\n' > locked; chmod 000 locked
printf 'n\n' > $'two\nlines'
git init -q nested; git -C nested -c user.name=t -c user.email=t@example.com commit -q --allow-empty -m n
rm clean.txt; mkdir clean.txt
rm -rf "$d"; run; d=$(snapdir); h=$(fp)
run --fingerprint "$d"
check "links, unreadable files, directories, and odd names keep the fingerprint steady" '[ $code -eq 0 ] && [ -n "$h" ] && [ -z "$err" ] && [ "$(fp)" = "$h" ] && [ "$(changed)" = none ] && [ "$(new_files)" = none ]'
check "each of them has a line" '(for n in dangling locked "two\\nlines" nested/ clean.txt; do grep -qF -- "$n" "$d/tree-state.txt" || exit 1; done)'
rm dangling; ln -s elsewhere dangling
git -C nested -c user.name=t -c user.email=t@example.com commit -q --allow-empty -m m
printf 'm\n' >> $'two\nlines'
run --fingerprint "$d"
check "a retargeted link, a moved nested repository, and the odd name are named" '[ "$(changed)" = "$(printf "dangling\nnested/\ntwo\\\\nlines")" ]'
chmod 644 locked; rm -rf "$d" clean.txt

# a snapshot directory inside the repository, not ignored
fresh --snapshots "$work/fingerprint/dir"
check "the snapshot directory's own files are not in the listing" '[ $code -eq 0 ] && ! grep -q code-review-snapshot "$d/tree-state.txt" && ! tr "\0" "\n" < "$d/untracked.z" | grep -q code-review-snapshot'
run --fingerprint "$d"
check "nor do they count as new" '[ "$(fp)" = "$h" ] && [ "$(new_files)" = none ]'
git add -A -- mod.txt; git commit -qm m
run --snapshots "$work/fingerprint/dir" HEAD
check "nor are they untracked files outside the review" '[ "$(outside | head -n 1)" = "untracked files outside the review: $(git ls-files --others --exclude-standard | grep -vc "$(basename "$(snapdir)")")" ]'
rm -rf "$d" "$(snapdir)"

# before the first commit
new_repo unborn
printf 's\n' > s.txt; git add s.txt
run
h=$(fp); d=$(snapdir)
check "with no commit yet there is still a fingerprint" '[ $code -eq 0 ] && [ -n "$h" ] && has_line "tree: matches" && grep -q " s.txt$" "$d/tree-state.txt"'
run --fingerprint "$d"
check "and it can be taken again" '[ $code -eq 0 ] && [ "$(fp)" = "$h" ] && [ "$(changed)" = none ]'
rm -rf "$d"
cd "$work" || exit 1

printf '\n%d failure(s)\n' "$fails"
[ "$fails" -eq 0 ]
