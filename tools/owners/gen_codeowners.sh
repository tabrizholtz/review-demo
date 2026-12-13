#!/usr/bin/env bash
#
# Build .github/CODEOWNERS from per-directory OWNERS files.
#
#   tools/owners/gen_codeowners.sh          # rewrite .github/CODEOWNERS
#   tools/owners/gen_codeowners.sh --check  # fail if it is out of date (CI)
#
# OWNERS format: one GitHub login per line, '#' starts a comment.
# The OWNERS file at the repo root covers everything else ('*').
# In CODEOWNERS the last matching line wins, so the root goes first and
# deeper directories come later.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

line_for() {  # line_for <dir> <pattern>
  local owners
  owners="$(sed -e 's/#.*//' -e 's/[[:space:]]//g' "$1/OWNERS" | grep -v '^$' | sed 's/^@*/@/' | awk '!seen[$0]++' | tr '\n' ' ')"
  [ -n "$owners" ] && echo "$2 ${owners% }"
}

generate() {
  echo "# GENERATED from OWNERS files by tools/owners/gen_codeowners.sh. Do not edit."
  [ -f OWNERS ] && line_for . "*"
  git ls-files '*/OWNERS' | awk -F/ '{print NF, $0}' | sort -n -k1,1 -k2 | cut -d' ' -f2- |
  while IFS= read -r f; do
    d="$(dirname "$f")"
    line_for "$d" "/$d/"
  done
}

OUT=.github/CODEOWNERS
if [ "${1:-}" = "--check" ]; then
  if ! diff -u "$OUT" <(generate); then
    echo "CODEOWNERS is out of date: run tools/owners/gen_codeowners.sh and commit." >&2
    exit 1
  fi
  echo "CODEOWNERS matches the OWNERS files."
else
  mkdir -p .github
  generate > "$OUT"
  echo "Wrote $OUT"
fi
