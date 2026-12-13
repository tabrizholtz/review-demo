#!/usr/bin/env bash
#
# Put the demo back to the start so you can rehearse again:
#   - closes every open PR and deletes its branch
#   - deletes every other remote branch except main
#   - moves main back to the `demo-start` tag (main protection paused briefly)
#   - WARNING: discards uncommitted changes in your local checkout
#   - resets your local main to match, and deletes local demo/* branches
#     and gh stack's records of the old stack
#
#   tools/github/reset.sh
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
source tools/github/lib.sh
trap 'set_enforcement active || true' EXIT

read -r -p "Reset $(demo_repo) to demo-start? This closes all open PRs. [y/N] " ok
[ "$ok" = "y" ] || exit 1

for pr in $(gh pr list --state open --json number -q '.[].number'); do
  gh pr close "$pr" --delete-branch
done

for b in $(git ls-remote --heads origin | awk '{print $2}' | sed 's|refs/heads/||' | grep -vx main); do
  git push -q origin --delete "$b" || true
done

set_enforcement disabled
git push -q --force origin "demo-start^{commit}:refs/heads/main"
set_enforcement active

git fetch -q --prune origin
git checkout -q main
git reset -q --hard origin/main

# Local leftovers: the demo's branches and gh stack's records of the old stack.
for b in $(git for-each-ref --format='%(refname:short)' 'refs/heads/demo/*'); do
  git branch -D "$b"
done
rm -rf .git/gh-stack .git/gh-stack.lock .git/gh-stack-operation.lock .git/downmerge-old-home
echo "Reset done: GitHub and your local main are back at demo-start."
