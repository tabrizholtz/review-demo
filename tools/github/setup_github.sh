#!/usr/bin/env bash
#
# One-time GitHub setup for the review demo. Run on your Mac from the repo root
# after `gh auth login` (as the author account):
#
#   tools/github/setup_github.sh <repo-name> [--solo] [--reviewer LOGIN]
#
#   --solo  you are the only account: PRs are still required, but need no
#           approval (GitHub never lets you approve your own PR). Rerun
#           without --solo once other owners have accepted their invites.
#   --reviewer LOGIN  also invite LOGIN as a collaborator: the account that
#           plays the reviewer in the demo (it is not an owner of anything).
#
# Run tools/owners/set_owners.sh first so the OWNERS files hold real logins.
#
# Creates a PUBLIC repo under your personal account, pushes main, and
# configures it for a rebase-only workflow:
#   - rebase merging only (no merge commits, no squash)
#   - main ruleset: PR + 1 approval, code owner approval, the
#     `affected-tests` and `owners-check` CI checks, linear history,
#     no force-push, no deletion
#   - every login in the OWNERS files (except you) as a collaborator
#   - tag `demo-start` on main, used by reset.sh
#
# Safe to rerun.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
NAME="${1:?usage: setup_github.sh <repo-name> [--solo] [--reviewer LOGIN]}"
shift
APPROVALS=1; OWNER_REVIEW=true; REVIEWER=""
while [ $# -gt 0 ]; do
  case "$1" in
    --solo) APPROVALS=0; OWNER_REVIEW=false ;;
    --reviewer) REVIEWER="${2:?--reviewer needs a login}"; shift ;;
    *) echo "unknown option: $1" >&2; exit 1 ;;
  esac
  shift
done
OWNER="$(gh api user -q .login)"
REPO="$OWNER/$NAME"
source tools/github/lib.sh

if grep -q '<' .github/CODEOWNERS; then
  echo "OWNERS files still hold placeholders: run tools/owners/set_owners.sh first." >&2; exit 1
fi
OWNER_LOGINS="$(grep -v '^#' .github/CODEOWNERS | tr ' ' '\n' | grep '^@' | sed 's/^@//' | sort -u | grep -vix "$OWNER" || true)"

if [ -n "$(git status --porcelain)" ]; then
  echo "Commit your changes first (git add -A && git commit)." >&2; exit 1
fi

echo "== Repo $REPO"
if ! gh repo view "$REPO" >/dev/null 2>&1; then
  gh repo create "$REPO" --public --source . --remote origin --push
else
  git remote get-url origin >/dev/null 2>&1 || git remote add origin "https://github.com/$REPO.git"
  git push -u origin main
fi

echo "== Merge settings: rebase only"
gh api -X PATCH "repos/$REPO" \
  -F allow_merge_commit=false -F allow_squash_merge=false -F allow_rebase_merge=true \
  -F delete_branch_on_merge=true -F allow_auto_merge=true >/dev/null

echo "== Owner collaborators"
for login in $OWNER_LOGINS $REVIEWER; do
  echo "   inviting $login"
  gh api -X PUT "repos/$REPO/collaborators/$login" -f permission=push >/dev/null || \
    echo "   (could not invite $login; check the login and add them under Settings > Collaborators)"
done

echo "== Ruleset on main"
RULESET=$(cat <<JSON
{
  "name": "$RULESET_NAME",
  "target": "branch",
  "enforcement": "active",
  "conditions": {"ref_name": {"include": ["~DEFAULT_BRANCH"], "exclude": []}},
  "rules": [
    {"type": "deletion"},
    {"type": "non_fast_forward"},
    {"type": "required_linear_history"},
    {"type": "pull_request", "parameters": {
      "required_approving_review_count": $APPROVALS,
      "dismiss_stale_reviews_on_push": false,
      "require_code_owner_review": $OWNER_REVIEW,
      "require_last_push_approval": false,
      "required_review_thread_resolution": false,
      "allowed_merge_methods": ["rebase"]}},
    {"type": "required_status_checks", "parameters": {
      "strict_required_status_checks_policy": false,
      "required_status_checks": [{"context": "affected-tests"}, {"context": "owners-check"}]}}
  ]
}
JSON
)
ID="$(ruleset_id)"
if [ -n "$ID" ]; then
  echo "$RULESET" | gh api -X PUT "repos/$REPO/rulesets/$ID" --input - >/dev/null
else
  echo "$RULESET" | gh api -X POST "repos/$REPO/rulesets" --input - >/dev/null
fi

echo "== Tag demo-start"
git tag -f demo-start
git push -f origin demo-start

echo
echo "Done: https://github.com/$REPO"
if [ "$APPROVALS" = 0 ]; then
  echo "Solo mode: PRs need no approval. Rerun without --solo after adding other owners."
else
  echo "Next: each owner account accepts its invite at https://github.com/$REPO/invitations"
fi
