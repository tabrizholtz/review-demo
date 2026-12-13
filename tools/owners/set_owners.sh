#!/usr/bin/env bash
#
# Fill in the placeholder logins in every OWNERS file, then regenerate
# CODEOWNERS:
#
#   tools/owners/set_owners.sh <you> <math-owner> <geometry-owner> <app-owner>
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
[ $# -eq 4 ] || { echo "usage: set_owners.sh <you> <math-owner> <geometry-owner> <app-owner>" >&2; exit 1; }
for f in $(git ls-files --cached --others --exclude-standard | grep -E '(^|/)OWNERS$'); do
  perl -pi -e "s/<you>/$1/g; s/<math-owner>/$2/g; s/<geometry-owner>/$3/g; s/<app-owner>/$4/g" "$f"
done
tools/owners/gen_codeowners.sh
