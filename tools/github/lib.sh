# Shared helpers for the demo scripts. Sourced, not run.
# Needs the GitHub CLI (gh), signed in as the repo owner.

RULESET_NAME="main-protection"

# owner/name of the "origin" remote
demo_repo() {
  gh repo view --json nameWithOwner -q .nameWithOwner
}

ruleset_id() {
  gh api "repos/$(demo_repo)/rulesets" -q ".[] | select(.name == \"$RULESET_NAME\") | .id"
}

# set_enforcement active|disabled
set_enforcement() {
  local id; id="$(ruleset_id)"
  [ -n "$id" ] || return 0
  gh api -X PUT "repos/$(demo_repo)/rulesets/$id" -f enforcement="$1" >/dev/null
  echo "main protection: $1"
}
