#!/usr/bin/env bash
#
# Put the demo back to the start so you can rehearse again:
#   - closes every open PR and deletes its branch
#   - deletes every other remote branch except main
#   - moves main back to the `demo-start` tag (main protection paused briefly)
#   - resets your local main to match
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
echo "Reset done. Local stack branches were left alone; delete them with: git branch -D <name>"
