#!/usr/bin/env bash
#
# Simulate other teams landing work on main while your stack is in review.
#
#   tools/github/churn.sh [N] [--conflict]
#
#   N           number of commits to land (default 10)
#   --conflict  also land one commit that appends to the end of math/arith.cc,
#               which conflicts with stack layer 1 (Clamp)
#
# Clean churn only touches strings/, app/main.cc and a changelog that is not a
# Bazel target, so a stack rebased over it has base-only changes.
#
# Commits are made in a throwaway worktree (your checkout is untouched), under
# made-up team names, and pushed straight to main with main protection paused
# for a few seconds. History stays linear.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
source tools/github/lib.sh

N=10; CONFLICT=0
for a in "$@"; do
  case "$a" in
    --conflict) CONFLICT=1 ;;
    *) N="$a" ;;
  esac
done

git fetch -q origin main
WT="$(mktemp -d)"
git worktree add -q --detach "$WT" origin/main
cleanup() {
  git worktree remove --force "$WT" 2>/dev/null || true
  set_enforcement active || true
}
trap cleanup EXIT

commit_as() {  # commit_as "<team>" "<message>"
  local email; email="$(echo "$1" | tr 'A-Z ' 'a-z-')@example.com"
  git -C "$WT" add -A
  git -C "$WT" -c user.name="$1" -c user.email="$email" commit -qm "$2"
}

STAMP="$(date +%H%M%S)"
for i in $(seq 1 "$N"); do
  case $((i % 3)) in
    0) echo "// $STAMP-$i: strings team tidy-up" >> "$WT/strings/text.cc"
       commit_as "Team Strings" "strings: tidy-up $STAMP-$i" ;;
    1) mkdir -p "$WT/docs"; echo "- $STAMP-$i: release note" >> "$WT/docs/CHANGES.md"
       commit_as "Team Docs" "docs: release note $STAMP-$i" ;;
    2) echo "// $STAMP-$i: app startup tweak" >> "$WT/app/main.cc"
       commit_as "Team App" "app: startup tweak $STAMP-$i" ;;
  esac
done

if [ "$CONFLICT" = 1 ]; then
  # Insert Negate() just before the closing namespace line, the same spot
  # stack layer 1 adds Clamp(), so rebasing layer 1 conflicts.
  perl -0pi -e 's|\}  // namespace math\s*\z|int Negate(int a) { return -a; }\n\n}  // namespace math\n|' "$WT/math/arith.cc"
  perl -0pi -e 's|(\}  // namespace math)|int Negate(int a);\n\n$1|' "$WT/math/arith.h"
  commit_as "Team Math" "math: add Negate"
  N=$((N + 1))
fi

set_enforcement disabled
git -C "$WT" push -q origin HEAD:main
set_enforcement active
echo "Landed $N commit(s) on main."
