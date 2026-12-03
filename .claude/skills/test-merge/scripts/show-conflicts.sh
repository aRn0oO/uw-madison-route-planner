#!/usr/bin/env bash
# Print the conflict blocks of every unmerged file, with the markers relabelled
# so it's obvious which side is "ours" and which is "theirs".
#
# Usage: show-conflicts.sh <ours-label> <theirs-label> [context-lines]
# Run from inside a repo that is mid-merge. Never modifies the working tree.
set -uo pipefail

ours_label=${1:?ours label required}
theirs_label=${2:?theirs label required}
ctx=${3:-3}

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

has_stage() { git cat-file -e ":$1:$2" 2>/dev/null; }

git diff --name-only --diff-filter=U -z | while IFS= read -r -d '' f; do
  echo "================================================================"
  echo "FILE: $f"
  echo "================================================================"

  # Stage 1 = common ancestor, 2 = ours, 3 = theirs.
  if ! has_stage 2 "$f" || ! has_stage 3 "$f"; then
    if has_stage 2 "$f"; then
      echo "Modify/delete conflict: THEIRS ($theirs_label) deleted this file; OURS ($ours_label) changed it."
      side=2
    else
      echo "Modify/delete conflict: OURS ($ours_label) deleted this file; THEIRS ($theirs_label) changed it."
      side=3
    fi
    if has_stage 1 "$f"; then
      echo "Changes the surviving side made since the common ancestor:"
      git diff ":1:$f" ":$side:$f" -- || true
    fi
    echo
    continue
  fi

  git show ":2:$f" >"$tmp/ours"
  git show ":3:$f" >"$tmp/theirs"
  if has_stage 1 "$f"; then
    git show ":1:$f" >"$tmp/base"
  else
    : >"$tmp/base" # add/add conflict: no common ancestor
    echo "(Both sides added this file independently — there is no common base.)"
  fi

  git merge-file -p --diff3 \
    -L "OURS: $ours_label" -L "BASE: common ancestor" -L "THEIRS: $theirs_label" \
    "$tmp/ours" "$tmp/base" "$tmp/theirs" >"$tmp/merged" 2>"$tmp/err"
  rc=$?
  if [ "$rc" -gt 127 ]; then
    echo "Could not render a textual conflict (likely a binary file): $(cat "$tmp/err")"
    echo
    continue
  fi

  # Print only the conflict blocks plus a little context, with line numbers.
  awk -v c="$ctx" '
    { line[NR] = $0 }
    /^<<<<<<< / { start = NR }
    /^>>>>>>> / { for (i = start - c; i <= NR + c; i++) show[i] = 1 }
    END {
      prev = 0
      for (i = 1; i <= NR; i++) {
        if (!show[i]) continue
        if (prev && i > prev + 1) print "   ..."
        printf "%5d | %s\n", i, line[i]
        prev = i
      }
    }
  ' "$tmp/merged"
  echo
done
