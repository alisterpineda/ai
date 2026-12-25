#!/usr/bin/env bash
# snapshot.sh — parse /swe:code-review's arguments, resolve the review target,
# and freeze its diff.
#
# Usage: snapshot.sh [--snapshots DIR] [--spec PATH|URL] [--slice N]
#                    [--model NAME] [--effort LEVEL] [--serious-only]
#                    [--observe] [--uncommitted | <target>]
#        snapshot.sh --fingerprint <snapshot dir> [--accept]
#
#   Flags may come in any order and on either side of the target, as
#   `--flag value` or `--flag=value`. The orchestrator passes the review's
#   arguments here unchanged, so every argument rule lives in this script.
#
#   --snapshots DIR  parent directory for the snapshot. Agent harnesses that
#                    give the session a scratchpad don't expose it to scripts,
#                    so pass it here. Without it: $REVIEW_SNAPSHOT_DIR, then
#                    $TMPDIR, then /tmp, the first one that is writable
#                    (sandboxes often make $TMPDIR read-only).
#   --spec PATH|URL  spec to review against: a readable file, or a GitHub
#                    issue or Azure DevOps work-item URL (printed as given;
#                    the orchestrator fetches it).
#   --slice N        a slice number; needs --spec. The spec reviewer finds the
#                    slice in whatever shape the spec uses.
#   --model NAME     reviewer/verifier model; passed through, not validated.
#   --effort LEVEL   low, medium, high, xhigh, or max. Printed as `default` when
#                    absent: the orchestrator takes the level from its table.
#   --serious-only   a review that reports only MAJOR and CRITICAL findings and
#                    unmet criteria. Printed as `serious only: yes`; the
#                    orchestrator applies it. /swe:implement passes it from its
#                    second review on, where it leaves minor findings unfixed.
#   --observe        the review also runs the project and judges what it
#                    produces. Typing it is the user's consent to run the code
#                    under review. Printed as `observe: yes`; this script runs
#                    nothing.
#   --fingerprint DIR  take the tree's fingerprint again for that snapshot, from
#                    inside the repository, and print it with
#                    `changed since the kept state:` (one path per line, `HEAD`
#                    when it moved, or `none`) and `new untracked files:` (those
#                    the snapshot didn't list, or `none`). Writes nothing, unless
#                    --accept follows the directory: the new listing then
#                    replaces tree-state.txt after the same output. Takes no
#                    other argument.
#   --uncommitted    all uncommitted changes including untracked files, staged
#                    or not. Takes no target. /swe:implement passes it, so a
#                    rename its run staged with `git mv` doesn't narrow the
#                    review to the index.
#
#   (none)        staged changes if anything is staged, else all uncommitted
#                 changes including untracked files
#   <branch|tag>  what HEAD adds relative to that ref (merge-base diff)
#   <A..B|A...B>  that range's diff
#   <commit>      that commit's own change (merge: against first parent;
#                 root: against the empty tree)
#
# Creates a fresh temporary directory and writes:
#   diff.patch      git's patch, for machines (git apply parses it), without the
#                   tracked files left out for their size
#   numbered.diff   the same patch with each hunk line prefixed by its old and
#                   new line numbers; reviewers read and cite this one
#   log.txt         the commit messages behind a committed target (none for
#                   staged or uncommitted changes)
#   uncaptured.txt  untracked files that could not be captured, if any
#   tree-state.txt  the listing the fingerprint hashes: HEAD's sha, then a line
#                   for each tracked file that differs from HEAD and for each
#                   untracked file
#   untracked.z     the untracked files present, NUL-terminated, so a later
#                   fingerprint covers these and no file that appears afterwards
# Prints a manifest on stdout (the parsed flags included) and never prints the
# diff or the log. After the flags it names `base`, the commit a committed
# target's diff starts from (`none` for staged or uncommitted changes and for a
# root commit), and `other authors`, the authors of its commits whose email
# isn't git's user.email.
#
# Then `tree`, whether the working tree is the code under review (`matches`, or
# `differs: <why>`); `fingerprint`, the hash of tree-state.txt; and
# `untracked files outside the review`, `none` or their number and then up to 20
# of them, one per line. They don't make the tree differ.
#
# Under Git Bash on Windows the manifest's paths are printed as C:/..., which
# tools outside the shell can open.
#
# A tracked file whose own diff is over $REVIEW_FILE_DIFF_MAX_BYTES bytes
# (default 262144) is left out of diff.patch and numbered.diff, and listed with
# that size in the manifest's `not reviewed` section, just before the uncaptured
# files. It stays in the file table and the `size:` line. The limit never
# applies to untracked files, which have their own:
#
# An untracked file over $REVIEW_UNTRACKED_MAX_BYTES (default 262144) is left
# out and listed as uncaptured with its size: it is usually a generated file,
# dump, or log the user never meant to add, and every reviewer would read it.
#
# Exit codes: 0 snapshot ready · 2 argument error · 3 nothing to review ·
#             1 unexpected failure

set -u

die() { local code=$1; shift; printf 'snapshot: %s\n' "$*" >&2; exit "$code"; }

# Under Git Bash on Windows, turn a path into the C:/... form: the manifest's
# paths are opened by tools outside this shell, and only MSYS programs resolve
# /tmp/... or /c/.... Everywhere else there is no cygpath and the path is kept.
native() {
  if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else printf '%s\n' "$1"; fi
}

# The fingerprint mode is read apart: it shares no argument with a review.
kept="" accept=0
case "${1:-}" in
  --fingerprint=*) first=$1; shift; set -- --fingerprint "${first#*=}" "$@";;
esac
if [ "${1:-}" = --fingerprint ]; then
  { [ $# -eq 2 ] || { [ $# -eq 3 ] && [ "$3" = --accept ]; }; } && [ -n "$2" ] ||
    die 2 "--fingerprint takes a snapshot directory, and only --accept after it"
  kept=$2
  [ $# -eq 2 ] || accept=1
  set --
fi

flags_help="supported flags: --spec <path or ticket URL>, --slice <n>, --model <name>, --effort <level>, --serious-only, --observe, in any order around one target, or --uncommitted in place of the target"
log_max_commits="${REVIEW_LOG_MAX_COMMITS:-100}"
untracked_max_bytes="${REVIEW_UNTRACKED_MAX_BYTES:-262144}"
file_diff_max_bytes="${REVIEW_FILE_DIFF_MAX_BYTES:-262144}"
target=""
have_target=0
snapshots="" spec="" slice="" model="" effort=""
have_spec=0 have_slice=0 uncommitted=0 serious=0 observe=0
while [ $# -gt 0 ]; do
  case "$1" in
    --*=*) flag=${1%%=*}; value=${1#*=}; shift; set -- "$flag" "$value" "$@"; continue;;
  esac
  case "$1" in
    --snapshots|--spec|--slice|--model|--effort)
      { [ $# -ge 2 ] && [ -n "$2" ] && [[ "$2" != --* ]]; } || die 2 "$1 needs a value ($flags_help)"
      case "$1" in
        --snapshots) snapshots=$2;;
        --spec) spec=$2; have_spec=1;;
        --slice) slice=$2; have_slice=1;;
        --model) model=$2;;
        --effort) effort=$2;;
      esac
      shift 2;;
    --uncommitted) uncommitted=1; shift;;
    --serious-only) serious=1; shift;;
    --observe) observe=1; shift;;
    -*) die 2 "unknown flag '$1' ($flags_help)";;
    *) [ "$have_target" -eq 0 ] || die 2 "expected at most one target, got '$target' and '$1' ($flags_help)"
       target=$1; have_target=1; shift;;
  esac
done

# Flag values, checked before any git work so an argument error never waits on
# the repository. Relative paths resolve against the caller's directory.
if [ -n "$effort" ]; then
  case "$effort" in
    low|medium|high|xhigh|max) ;;
    *) die 2 "'$effort' is not a valid --effort level: use low, medium, high, xhigh, or max";;
  esac
fi
if [ "$have_slice" -eq 1 ] && [ "$have_spec" -eq 0 ]; then
  die 2 "--slice needs --spec ($flags_help)"
fi
github_issue='^https://github\.com/[^/]+/[^/]+/issues/[0-9]+([?#].*)?$'
ado_item='^https://(dev\.azure\.com/[^/]+|[^/.]+\.visualstudio\.com)/[^/]+/_workitems/edit/[0-9]+([?#].*)?$'
if [ "$have_spec" -eq 1 ]; then
  if [[ "$spec" =~ $github_issue ]] || [[ "$spec" =~ $ado_item ]]; then
    spec_abs=$spec
  elif [[ "$spec" =~ ^https?:// ]]; then
    die 2 "--spec '$spec' is not a GitHub issue or Azure DevOps work-item URL; pass one of those or a file path"
  else
    { [ -f "$spec" ] && [ -r "$spec" ]; } || die 2 "--spec '$spec' is not a readable file"
    spec_abs=$(native "$(cd "$(dirname "$spec")" && pwd)/$(basename "$spec")")
  fi
fi
if [ "$have_slice" -eq 1 ]; then
  [[ "$slice" =~ ^[1-9][0-9]*$ ]] || die 2 "--slice takes a slice number, got '$slice'"
fi
if [ "$uncommitted" -eq 1 ] && [ "$have_target" -eq 1 ]; then
  die 2 "--uncommitted takes no target, got '$target' ($flags_help)"
fi
if [ -n "$snapshots" ]; then
  [ -d "$snapshots" ] || die 2 "snapshot root '$snapshots' is not a directory"
  snapshots="$(cd "$snapshots" && pwd)"
fi

if [ -n "$kept" ]; then
  { [ -f "$kept/tree-state.txt" ] && [ -f "$kept/untracked.z" ]; } ||
    die 2 "'$kept' holds no tree-state.txt and untracked.z: not a snapshot directory"
  kept=$(cd "$kept" && pwd)
fi

toplevel=$(git rev-parse --show-toplevel 2>/dev/null) || die 2 "not inside a git repository"
cd "$toplevel" || die 1 "cannot enter $toplevel"

# Standard a/ b/ prefixes and no color, whatever the user's git config says —
# git apply --numstat and the reviewers' file:line citations depend on them.
# quotePath off keeps non-ASCII filenames literal instead of octal-escaped.
# suppressBlankEmpty off keeps every context line's leading space, which the
# numbering below relies on.
git=(git -c diff.noprefix=false -c diff.mnemonicPrefix=false -c color.diff=false
     -c core.quotePath=false -c diff.suppressBlankEmpty=false)
# Never run a repo-configured external diff driver or textconv filter: the
# snapshot must be git's own patch, and this script runs unattended.
diffopts=(--no-ext-diff --no-textconv)
empty_tree=$(git hash-object -t tree /dev/null)

# Where a snapshot directory lies inside the repository, empty when outside. Its
# own files are no part of the tree's state, ignored by git or not.
inside_repo() {
  local top dir
  top=$(pwd -P)
  dir=$(cd "$1" && pwd -P) || return 1
  case "$dir" in "$top"/*) printf '%s\n' "${dir#"$top"/}";; esac
}

# The untracked files present, NUL-terminated, without those under $own.
untracked_now() (
  set -o pipefail
  git ls-files -z --others --exclude-standard | while IFS= read -r -d '' p; do
    if [ -z "$own" ] || [[ "$p" != "$own"/* ]]; then printf '%s\0' "$p"; fi
  done
)

# NUL-terminated paths as sorted lines. A newline in a name is written as \n, so
# that no file name can add a line to what is printed.
name_lines() {
  local p nl=$'\n'
  while IFS= read -r -d '' p; do printf '%s\n' "${p//$nl/\\n}"; done | LC_ALL=C sort
}

# A line for each NUL-terminated path: its cksum, or what it is when cksum can't
# sum it or would read something else. Plain files are summed in bulk. Each name
# is passed as ./name, so that one like - or -x stays a file name.
file_lines() {
  local p f name sha nl=$'\n' plain=()
  while IFS= read -r -d '' p; do
    f=./$p
    name=${p//$nl/\\n}
    if [ -L "$f" ]; then
      printf 'link %s %s\n' "$(printf '%s' "$(readlink "$f")" | cksum)" "$name"
    elif [ ! -e "$f" ]; then
      printf 'missing %s\n' "$name"
    elif [ -d "$f" ]; then
      # A submodule or nested repository: its commit is what can be told of it.
      sha=-
      if [ -e "$f/.git" ]; then sha=$(git -C "$f" rev-parse --verify --quiet HEAD) || sha=-; fi
      printf 'dir %s %s\n' "$sha" "$name"
    elif [ ! -f "$f" ]; then
      printf 'special %s\n' "$name"
    elif [ ! -r "$f" ]; then
      printf 'unreadable %s\n' "$name"
    elif [ "$name" != "$p" ]; then
      printf '%s %s\n' "$(cksum < "$f")" "$name"
    else
      plain+=("$f")
    fi
  done
  [ "${#plain[@]}" -eq 0 ] || printf '%s\0' "${plain[@]}" | { xargs -0 cksum -- || :; } |
    LC_ALL=C sed 's|^\([0-9]* [0-9]* \)\./|\1|'
}

# The tree's state: HEAD, then a line for each tracked file that differs from it
# and each file in the untracked list $1.
state_listing() (
  set -o pipefail
  if head=$(git rev-parse --verify --quiet HEAD^{commit}); then
    from=$head
  else
    head=none from=$empty_tree
  fi
  printf 'HEAD %s\n' "$head"
  { "${git[@]}" diff "${diffopts[@]}" --name-only --no-renames -z "$from" -- && cat "$1"; } |
    file_lines | LC_ALL=C sort -u
)

if [ -n "$kept" ]; then
  own=$(inside_repo "$kept") || die 1 "cannot enter $kept"
  listing=$(state_listing "$kept/untracked.z") || die 1 "could not list the tree's state"
  now=$(set -o pipefail; untracked_now | name_lines) || die 1 "could not list untracked files"
  # A line in only one of the two listings names a file that changed.
  differing=$({ cat "$kept/tree-state.txt"; printf '%s\n' "$listing"; } | LC_ALL=C sort | LC_ALL=C uniq -u |
    LC_ALL=C sed -e 's/^HEAD [^ ]*$/HEAD/' -e t \
      -e 's/^[0-9][0-9]* [0-9][0-9]* //' -e t \
      -e 's/^link [0-9]* [0-9]* //' -e t \
      -e 's/^dir [^ ]* //' -e t \
      -e 's/^missing //' -e t \
      -e 's/^unreadable //' -e t \
      -e 's/^special //' | LC_ALL=C sort -u)
  appeared=$(LC_ALL=C comm -13 <(name_lines < "$kept/untracked.z") <(printf '%s\n' "$now"))
  printf 'fingerprint: %s\n' "$(printf '%s\n' "$listing" | git hash-object --stdin)"
  printf 'changed since the kept state:\n%s\n' "${differing:-none}"
  printf 'new untracked files:\n%s\n' "${appeared:-none}"
  if [ "$accept" -eq 1 ]; then
    printf '%s\n' "$listing" > "$kept/tree-state.txt" || die 1 "cannot write $kept/tree-state.txt"
  fi
  exit 0
fi

is_ref() {
  git show-ref --verify --quiet "refs/heads/$1" ||
  git show-ref --verify --quiet "refs/remotes/$1" ||
  git show-ref --verify --quiet "refs/tags/$1"
}

# logcmd selects the commits whose messages state the change's intent; it stays
# empty for staged and uncommitted changes, which have no messages yet.
untracked=0
logcmd=()
# The commit a committed target's diff starts from: where what the code under
# review changed can still be read as it was.
diff_base=none
# The commit a committed target ends at; empty for staged and uncommitted changes.
ends_at=""
if [ -z "$target" ]; then
  if [ "$uncommitted" -eq 0 ] && ! git diff --cached --quiet 2>/dev/null; then
    scope="staged changes"
    cmd=(diff --cached)
  else
    base=$(git rev-parse --verify --quiet HEAD^{commit}) || base=$empty_tree
    scope="uncommitted changes"
    cmd=(diff "$base")
    untracked=1
  fi
elif [[ "$target" == *..* ]]; then
  # Validate each endpoint as a commit; a bare rev-parse of the whole token would
  # happily accept a path that merely contains "..".
  left=${target%%..*}; right=${target#"$left"..}; right=${right#.}
  for side in "${left:-HEAD}" "${right:-HEAD}"; do
    git rev-parse --verify --quiet "$side^{commit}" >/dev/null || die 2 "cannot resolve '$side' in range '$target'"
  done
  scope="range $target"
  ends_at=${right:-HEAD}
  cmd=(diff "$target")
  if [[ "$target" == *...* ]]; then
    # A three-dot diff runs from the merge base, so its log does too.
    mb=$(git merge-base "${left:-HEAD}" "${right:-HEAD}") || die 2 "'$target' has no merge base"
    logcmd=("$mb..${right:-HEAD}")
    diff_base=$mb
  else
    logcmd=("${left:-HEAD}..${right:-HEAD}")
    diff_base=$(git rev-parse "${left:-HEAD}^{commit}")
  fi
elif is_ref "$target"; then
  git rev-parse --verify --quiet HEAD^{commit} >/dev/null || die 2 "no HEAD to compare against '$target'"
  scope="changes on HEAD relative to $target (merge base)"
  cmd=(diff "$target...HEAD")
  ends_at=HEAD
  logcmd=("$target..HEAD")
  # A base with no merge base fails at the diff, which names the command.
  diff_base=$(git merge-base "$target" HEAD) || diff_base=none
elif commit=$(git rev-parse --verify --quiet "$target^{commit}"); then
  short=$(git rev-parse --short "$commit")
  ends_at=$commit
  parents=$(git rev-list --parents -n 1 "$commit" | wc -w)
  parents=$((parents - 1))
  if [ "$parents" -eq 0 ]; then
    scope="commit $short (root commit, against the empty tree)"
    cmd=(diff "$empty_tree" "$commit")
    logcmd=(-1 "$commit")
  elif [ "$parents" -ge 2 ]; then
    scope="commit $short (merge, against first parent)"
    cmd=(diff "$commit^1" "$commit")
    diff_base=$(git rev-parse "$commit^1")
    # The diff carries everything the merge brought in, so the log does too.
    logcmd=("$commit^1..$commit")
  else
    scope="commit $short"
    cmd=(diff "$commit^1" "$commit")
    diff_base=$(git rev-parse "$commit^1")
    logcmd=(-1 "$commit")
  fi
else
  die 2 "'$target' is not a branch, tag, commit, or commit range (paths are not supported)"
fi

# The first candidate root where a directory can actually be created wins. An
# explicit --snapshots is the only candidate when given.
if [ -n "$snapshots" ]; then
  roots=("$snapshots")
else
  roots=()
  [ -n "${REVIEW_SNAPSHOT_DIR:-}" ] && roots+=("$REVIEW_SNAPSHOT_DIR")
  [ -n "${TMPDIR:-}" ] && roots+=("$TMPDIR")
  roots+=(/tmp)
fi
snap=""
for root in "${roots[@]}"; do
  [ -d "$root" ] || continue
  snap=$(mktemp -d "$root/code-review-snapshot.XXXXXX" 2>/dev/null) && break
  snap=""
done
[ -n "$snap" ] || die 1 "cannot create a snapshot directory in any of: ${roots[*]}"
snap=$(native "$snap")
patch="$snap/diff.patch"
own=$(inside_repo "$snap") || { rm -rf "$snap"; die 1 "cannot enter $snap"; }

# The tracked and untracked patches are kept apart until the size limit has been
# applied to the tracked one.
tracked="$snap/tracked.patch"
added_patch="$snap/untracked.patch"
"${git[@]}" "${cmd[@]}" "${diffopts[@]}" > "$tracked" || { rm -rf "$snap"; die 1 "git ${cmd[*]} failed"; }
: > "$added_patch"

if [ "$untracked" -eq 1 ]; then
  # Each path goes through a variable, never into command text: filenames are
  # untrusted and may hold spaces, non-ASCII bytes, or shell metacharacters.
  # `git diff --no-index` exits 1 both when it wrote a hunk and when it could
  # not read the file, so success is judged by bytes appended.
  while IFS= read -r -d '' p; do
    size=$(wc -c < "$p" 2>/dev/null | tr -d ' ')
    if [ -n "$size" ] && [ "$size" -gt "$untracked_max_bytes" ]; then
      printf '%s (%s bytes, over %s)\n' "$p" "$size" "$untracked_max_bytes" >> "$snap/uncaptured.txt"
      continue
    fi
    before=$(wc -c < "$added_patch")
    "${git[@]}" diff "${diffopts[@]}" --no-index -- /dev/null "$p" >> "$added_patch" 2>/dev/null
    after=$(wc -c < "$added_patch")
    [ "$after" -gt "$before" ] || printf '%s\n' "$p" >> "$snap/uncaptured.txt"
  done < <(untracked_now)
fi

# One `git apply --numstat` row per `diff --git` section, in patch order. git
# apply fails on a patch with no section, such as an empty one.
rows=""
if grep -q '^diff --git ' "$tracked"; then
  rows=$("${git[@]}" apply --numstat "$tracked") || { rm -rf "$snap"; die 1 "git apply could not parse $tracked"; }
fi

# Leave out each tracked file over the limit: the nth section belongs to the
# path on the nth row. Sizes are summed by path, since a change of file type is
# two sections under one path. A submodule summary (diff.submodule=log) or an
# unmerged-path notice has no row: it ends a section and is always kept. No
# line inside a hunk can pass for any of these, as each begins with +, -, a
# space, or a backslash. awk reads the rows from a file: a large change's rows
# are more than the system takes in arguments and environment, and getline
# leaves their backslashes alone.
left_out=""
if [ -n "$rows" ]; then
  printf '%s\n' "$rows" > "$snap/rows.txt" || { rm -rf "$snap"; die 1 "cannot write $snap/rows.txt"; }
  left_out=$(rows_file="$snap/rows.txt" max="$file_diff_max_bytes" src="$tracked" dst="$patch" LC_ALL=C awk '
    function track(line) {
      if (line ~ /^diff --git /) { s++; inside = 1 }
      else if (line ~ /^(Submodule |\* Unmerged path )/) inside = 0
    }
    BEGIN {
      src = ENVIRON["src"]; dst = ENVIRON["dst"]; max = ENVIRON["max"] + 0
      rows_file = ENVIRON["rows_file"]
      while ((r = (getline p < rows_file)) > 0) { sub(/^[^\t]*\t[^\t]*\t/, "", p); path[++nrows] = p }
      if (r < 0) exit 1
      close(rows_file)
      while ((r = (getline line < src)) > 0) {
        track(line)
        if (inside) size[path[s]] += length(line) + 1
      }
      if (r < 0 || s != nrows) exit 1
      close(src)
      printf "" > dst
      s = 0; inside = 0
      while ((getline line < src) > 0) {
        track(line)
        if (!inside || size[path[s]] <= max) print line > dst
      }
      for (i = 1; i <= nrows; i++) {
        p = path[i]
        if (size[p] > max && !(p in named)) { named[p] = 1; printf "%s (%d bytes)\n", p, size[p] }
      }
    }') || { rm -rf "$snap"; die 1 "could not split $tracked into its files"; }
fi
# With nothing left out, git's patch is used byte for byte.
[ -n "$left_out" ] || cp "$tracked" "$patch" || { rm -rf "$snap"; die 1 "cannot write $patch"; }
cat "$added_patch" >> "$patch" || { rm -rf "$snap"; die 1 "cannot write $patch"; }

# The file table lists every changed file, left out or not.
files=$rows
if [ -s "$added_patch" ]; then
  added_rows=$("${git[@]}" apply --numstat "$added_patch") || { rm -rf "$snap"; die 1 "git apply could not parse $added_patch"; }
  files=${files:+$files$'\n'}$added_rows
fi
rm -f "$tracked" "$added_patch" "$snap/rows.txt"

if [ -n "$left_out" ] && ! grep -q '^diff --git ' "$patch"; then
  message="every changed file was left out: $(printf '%s\n' "$left_out" |
    sed "s/ bytes)\$/ bytes of diff, over $file_diff_max_bytes)/" | paste -sd ';' -)"
  # The submodule summaries and unmerged-path notices that have no section.
  if [ -s "$patch" ]; then
    message="$message; also not reviewed: $(grep -E '^(Submodule |\* Unmerged path )' "$patch" | paste -sd ';' -)"
  fi
  if [ -s "$snap/uncaptured.txt" ]; then
    message="$message; untracked files that could not be captured: $(paste -sd ';' "$snap/uncaptured.txt")"
  fi
  rm -rf "$snap"
  die 3 "nothing to review: $message"
fi

if [ ! -s "$patch" ]; then
  if [ -s "$snap/uncaptured.txt" ]; then
    skipped=$(paste -sd ';' "$snap/uncaptured.txt")
    rm -rf "$snap"
    die 3 "nothing to review: the only changes are untracked files that could not be captured: $skipped"
  fi
  rm -rf "$snap"
  [ -z "$target" ] && die 3 "nothing to review: the working tree is clean (pass a branch, commit, or commit range to review something else)"
  die 3 "nothing to review: '$target' resolves to an empty diff ($scope)"
fi

# Prefixes and quoting are forced above, so git apply always parses the frozen
# patch; if it ever does not, the snapshot is unusable.
"${git[@]}" apply --numstat "$patch" >/dev/null || { rm -rf "$snap"; die 1 "git apply could not parse $patch"; }

# Numbered copy for reviewers: "<old> <new> | <patch line>". Hunk bodies are
# walked by the counts in their @@ header, never by pattern, because a removed
# line whose text starts with "-- " reads as "--- " and would pass for a file
# header. Lines outside hunks get blank number columns.
awk '
  function cols(o, n) { return sprintf("%6s %6s | ", o, n) }
  BEGIN { print "#  old    new | patch line  (cite the new number for + and context lines, the old number for - lines)" }
  rem_old > 0 || rem_new > 0 {
    c = substr($0, 1, 1)
    if (c == "+") { printf "%s%s\n", cols("", new), $0; new++; rem_new--; next }
    if (c == "-") { printf "%s%s\n", cols(old, ""), $0; old++; rem_old--; next }
    if (c == "\\") { printf "%s%s\n", cols("", ""), $0; next }
    printf "%s%s\n", cols(old, new), $0; old++; new++; rem_old--; rem_new--; next
  }
  /^@@ -[0-9]/ {
    h = $0; sub(/^@@ -/, "", h); split(h, part, " ")
    k = split(part[1], o, ","); old = o[1] + 0; rem_old = (k > 1) ? o[2] + 0 : 1
    sub(/^\+/, "", part[2])
    k = split(part[2], n, ","); new = n[1] + 0; rem_new = (k > 1) ? n[2] + 0 : 1
  }
  { printf "%s%s\n", cols("", ""), $0 }
' "$patch" > "$snap/numbered.diff" || { rm -rf "$snap"; die 1 "could not number $patch"; }

# Size from the same numstat. Binary rows carry "-" for both counts.
read -r nfiles added deleted < <(printf '%s\n' "$files" | awk '
  { n++; if ($1 != "-") a += $1; if ($2 != "-") d += $2 }
  END { printf "%d %d %d\n", n, a, d }')
lines=$((added + deleted))

# Everyone but the user who wrote a reviewed commit, over all of them, not only
# those whose messages are kept: running the code runs their work too. Emails
# are compared ignoring case, as the commits record them: a .mailmap is part of
# what is reviewed, so it settles only the names. With no email configured, no
# author passes for the user. An author named `none`, or with an empty name, is
# printed with the email, so the line can't read as if there were no one. Git
# doesn't check any of this: a commit's author is whoever it says it is. The
# user's email goes through the environment so backslashes stay as they are.
others=""
if [ "${#logcmd[@]}" -gt 0 ]; then
  authors=$("${git[@]}" log --no-show-signature --reverse --format='%ae%x09%aN' "${logcmd[@]}") ||
    { rm -rf "$snap"; die 1 "git log ${logcmd[*]} failed"; }
  others=$(printf '%s\n' "$authors" | me="$(git config user.email)" awk -F '\t' '
    NF && (ENVIRON["me"] == "" || tolower($1) != tolower(ENVIRON["me"])) {
      label = $2
      if (label == "" || label == "none") label = label (label == "" ? "" : " ") "<" $1 ">"
      if (!seen[label]++) list = list (list == "" ? "" : ", ") label
    }
    END { print list }')
fi

# Commit messages, oldest first so they read as the change's story. Capped:
# a long branch's early messages say little about its final state.
if [ "${#logcmd[@]}" -gt 0 ]; then
  ncommits=$(git rev-list --count "${logcmd[@]}") || { rm -rf "$snap"; die 1 "git rev-list ${logcmd[*]} failed"; }
  "${git[@]}" log --reverse --format='commit %h%n%B' --max-count="$log_max_commits" "${logcmd[@]}" > "$snap/log.txt" ||
    { rm -rf "$snap"; die 1 "git log ${logcmd[*]} failed"; }
  if [ "$ncommits" -gt "$log_max_commits" ]; then
    log="$snap/log.txt ($ncommits commits; the newest $log_max_commits kept)"
  else
    log="$snap/log.txt ($ncommits commits)"
  fi
else
  log="none ($scope have no commit messages)"
fi

# Whether the working tree is the code under review, so running it shows that
# code. Untracked files outside the review are named instead.
tree=matches
if [ -n "$ends_at" ]; then
  end=$(git rev-parse --verify "$ends_at^{commit}")
  if [ "$end" != "$(git rev-parse --verify --quiet HEAD^{commit})" ]; then
    tree="differs: the review ends at $(git rev-parse --short "$end"), not at HEAD"
  elif ! "${git[@]}" diff "${diffopts[@]}" --quiet HEAD --; then
    tree="differs: uncommitted changes to tracked files"
  fi
elif [ "$untracked" -eq 0 ] && ! "${git[@]}" diff "${diffopts[@]}" --quiet; then
  tree="differs: unstaged changes to tracked files"
fi

untracked_now > "$snap/untracked.z" || { rm -rf "$snap"; die 1 "could not list untracked files"; }
listing=$(state_listing "$snap/untracked.z") || { rm -rf "$snap"; die 1 "could not list the tree's state"; }
printf '%s\n' "$listing" > "$snap/tree-state.txt" || { rm -rf "$snap"; die 1 "cannot write $snap/tree-state.txt"; }
fingerprint=$(git hash-object --stdin < "$snap/tree-state.txt")
# An uncommitted review holds the untracked files, or lists them as uncaptured.
outside=""
[ "$untracked" -eq 1 ] || outside=$(name_lines < "$snap/untracked.z")

printf 'snapshot: %s\n' "$snap"
printf 'scope: %s\n' "$scope"
printf 'diff: %s\n' "$snap/numbered.diff"
printf 'size: %d files, %d lines changed (%d added, %d deleted)\n' "$nfiles" "$lines" "$added" "$deleted"
printf 'log: %s\n' "$log"
if [ "$have_spec" -eq 1 ]; then printf 'spec: %s\n' "$spec_abs"; else printf 'spec: none\n'; fi
printf 'slice: %s\n' "${slice:-none}"
printf 'model: %s\n' "${model:-default}"
printf 'effort: %s\n' "${effort:-default}"
if [ "$serious" -eq 1 ]; then printf 'serious only: yes\n'; else printf 'serious only: no\n'; fi
if [ "$observe" -eq 1 ]; then printf 'observe: yes\n'; else printf 'observe: no\n'; fi
printf 'base: %s\n' "$diff_base"
printf 'other authors: %s\n' "${others:-none}"
printf 'tree: %s\n' "$tree"
printf 'fingerprint: %s\n' "$fingerprint"
if [ -z "$outside" ]; then
  printf 'untracked files outside the review: none\n'
else
  printf 'untracked files outside the review: %d\n' "$(printf '%s\n' "$outside" | wc -l)"
  printf '%s\n' "$outside" | head -n 20
fi
printf 'files (added\tdeleted\tpath; - for binary):\n%s\n' "$files"
printf 'not reviewed (a diff over %s bytes):\n%s\n' "$file_diff_max_bytes" "${left_out:-none}"
printf 'uncaptured untracked files:\n'
if [ -s "$snap/uncaptured.txt" ]; then cat "$snap/uncaptured.txt"; else printf 'none\n'; fi
