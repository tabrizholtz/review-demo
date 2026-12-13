#!/usr/bin/env bash
#
# Simulate a "downmerge" into a long-lived feature branch: the feature branch
# is rebased onto main and force-pushed, so every open PR based on it suddenly
# contains the feature branch's OLD commits.
#
#   tools/github/downmerge.sh setup   # create home branch `home/feature` (2 commits)
#                                     # and a PR against it (branch demo/home-change)
#   tools/github/downmerge.sh run     # land work on main, rebase the home branch
#                                     # onto it, force-push: the downmerge
#   tools/github/downmerge.sh fix     # the author's fix: rebase the PR onto the
#                                     # new home branch and push
#   tools/github/downmerge.sh clean   # close the PR, delete both branches
#
# The home branch has no protection rules, like a feature/home branch.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

HOME_BRANCH=home/feature
PR_BRANCH=demo/home-change
STATE=.git/downmerge-old-home   # remembers the home tip before the downmerge

commit_as() {  # commit_as "<name>" "<message>" <files...>  (in the current checkout)
  local name="$1" msg="$2"; shift 2
  local email; email="$(echo "$name" | tr 'A-Z ' 'a-z-')@example.com"
  git add -- "$@"
  git -c user.name="$name" -c user.email="$email" commit -qm "$msg" -- "$@"
}

need_clean() {
  [ -z "$(git status --porcelain --untracked-files=no)" ] || { echo "Commit or stash your changes first." >&2; exit 1; }
}

setup() {
  need_clean
  git fetch -q origin
  git checkout -q -B "$HOME_BRANCH" origin/main
  mkdir -p docs
  echo "- feature branch work 1" >> docs/HOME.md; commit_as "Team Feature" "feature: branch work 1" docs/HOME.md
  echo "- feature branch work 2" >> docs/HOME.md; commit_as "Team Feature" "feature: branch work 2" docs/HOME.md
  git push -q -f -u origin "$HOME_BRANCH"

  git checkout -q -B "$PR_BRANCH" "$HOME_BRANCH"
  echo "// change for review on the home branch" >> strings/text.cc
  git commit -qm "strings: change for review on the home branch" -- strings/text.cc
  git push -q -f -u origin "$PR_BRANCH"
  gh pr create --base "$HOME_BRANCH" --head "$PR_BRANCH" \
    --title "Change on the home branch (downmerge test)" \
    --body "A PR based on $HOME_BRANCH, to see what happens when $HOME_BRANCH is force-pushed by a downmerge."
  echo
  echo "PR is open with 1 commit. Open it in GitHub and Reviewable, mark it reviewed,"
  echo "then run: tools/github/downmerge.sh run"
}

run() {
  need_clean
  git fetch -q origin
  git rev-parse "origin/$HOME_BRANCH" > "$STATE"
  # other teams land work on main
  tools/github/churn.sh 3
  git fetch -q origin
  # the downmerge: rebase the home branch onto main and force-push it
  local wt; wt="$(mktemp -d)"
  git worktree add -q --detach "$wt" "origin/$HOME_BRANCH"
  git -C "$wt" -c user.name="Downmerge Bot" -c user.email=downmerge@example.com rebase -q origin/main
  git -C "$wt" push -q -f origin "HEAD:$HOME_BRANCH"
  git worktree remove --force "$wt"
  git fetch -q origin
  echo
  echo "Downmerge done: $HOME_BRANCH was rebased onto main and force-pushed."
  echo "Commits the PR now appears to contain (should be just 1):"
  git log --oneline "origin/$HOME_BRANCH..origin/$PR_BRANCH"
  echo
  echo "Look at the PR in GitHub and in Reviewable now. Then run: tools/github/downmerge.sh fix"
}

fix() {
  need_clean
  git fetch -q origin
  local old; old="$(cat "$STATE")"
  git checkout -q "$PR_BRANCH"
  git reset -q --hard "origin/$PR_BRANCH"
  # Replay only the PR's own commits (those after the old home tip) onto the new home tip.
  git rebase --onto "origin/$HOME_BRANCH" "$old"
  git push -q --force-with-lease
  echo
  echo "PR rebased onto the new $HOME_BRANCH. Commits in the PR now:"
  git log --oneline "origin/$HOME_BRANCH..HEAD"
  echo
  echo "Look at the PR again in GitHub and in Reviewable."
}

clean() {
  local pr; pr="$(gh pr list --head "$PR_BRANCH" --json number -q '.[0].number' || true)"
  [ -n "$pr" ] && gh pr close "$pr" --delete-branch || true
  git push -q origin --delete "$HOME_BRANCH" 2>/dev/null || true
  git checkout -q main
  git branch -D "$PR_BRANCH" "$HOME_BRANCH" 2>/dev/null || true
  rm -f "$STATE"
  echo "Cleaned up."
}

case "${1:-}" in
  setup) setup ;; run) run ;; fix) fix ;; clean) clean ;;
  *) sed -n '2,17p' "$0"; exit 1 ;;
esac
