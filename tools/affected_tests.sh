#!/usr/bin/env bash
#
# Run only the cc_test targets affected by changes since BASE_REF.
#
#   tools/affected_tests.sh [--list] [BASE_REF]
#
#   BASE_REF  git ref to diff against (default: HEAD). Uncommitted and
#             untracked files are included, so you can demo without committing.
#             In CI use the merge base, e.g. origin/main.
#   --list    print the affected tests instead of running them.
#
# How it works:
#   1. git tells us which files changed.
#   2. Each changed file is mapped to a Bazel label (//pkg:file). A changed
#      BUILD file maps to every target in its package (//pkg:all).
#   3. bazel query finds every cc_test that depends, directly or
#      transitively, on any of those labels:
#        kind(cc_test, rdeps(//..., set(<changed labels>)))
#   4. bazel test runs just those.

set -euo pipefail

LIST_ONLY=0
if [[ "${1:-}" == "--list" ]]; then LIST_ONLY=1; shift; fi
BASE_REF="${1:-HEAD}"

# Work from the Bazel workspace root (the folder with MODULE.bazel). It may sit
# below the git repo's root, so ask git for paths relative to here, and only
# for files under here.
cd "$(dirname "$0")/.."

# --- 1. Changed files -------------------------------------------------------
# (while-read instead of mapfile so this also runs on macOS's bash 3.2)
CHANGED=()
while IFS= read -r line; do CHANGED+=("$line"); done < <(
  { git diff --name-only --relative "$BASE_REF" -- .; git ls-files --others --exclude-standard -- .; } | sort -u
)

if [[ ${#CHANGED[@]} -eq 0 ]]; then
  echo "No changed files since $BASE_REF."
  exit 0
fi

echo "Changed files since $BASE_REF:"
printf '  %s\n' "${CHANGED[@]}"

# --- 2. Files -> labels -----------------------------------------------------
# Find the Bazel package that owns a path: the nearest directory with a BUILD file.
owning_package() {
  local dir
  dir="$(dirname "$1")"
  while true; do
    if [[ -f "$dir/BUILD.bazel" || -f "$dir/BUILD" ]]; then
      [[ "$dir" == "." ]] && echo "" || echo "$dir"
      return 0
    fi
    [[ "$dir" == "." ]] && return 1
    dir="$(dirname "$dir")"
  done
}

RUN_ALL=0
LABELS=()
for f in "${CHANGED[@]}"; do
  case "$f" in
    # Changes to global config can affect every target.
    MODULE.bazel|MODULE.bazel.lock|.bazelrc|.bazelversion|WORKSPACE*)
      RUN_ALL=1 ;;
  esac
  [[ -e "$f" ]] || continue   # deleted: the BUILD file that used it must also have changed
  base="$(basename "$f")"
  if [[ "$base" == "BUILD" || "$base" == "BUILD.bazel" ]]; then
    pkg="$(dirname "$f")"; [[ "$pkg" == "." ]] && pkg=""
    LABELS+=("//$pkg:all")
  elif pkg="$(owning_package "$f")"; then
    rel="${f#"$pkg"/}"
    LABELS+=("//$pkg:$rel")
  fi
done

# --- 3. Labels -> affected cc_test targets ----------------------------------
if [[ $RUN_ALL -eq 1 ]]; then
  echo "Global Bazel config changed: selecting every cc_test."
  QUERY='kind(cc_test, //...)'
elif [[ ${#LABELS[@]} -eq 0 ]]; then
  echo "No changed files belong to a Bazel package. Nothing to test."
  exit 0
else
  QUERY="kind(cc_test, rdeps(//..., set(${LABELS[*]})))"
fi

echo
echo "bazel query '$QUERY'"

# --keep_going: changed files that aren't Bazel targets (README.md, notes.txt)
# are reported as errors and skipped; Bazel then exits with code 3.
ERR_FILE="$(mktemp)"
trap 'rm -f "$ERR_FILE"' EXIT
set +e
QUERY_OUT="$(bazel query --keep_going --noshow_progress "$QUERY" 2>"$ERR_FILE")"
rc=$?
set -e
if [[ $rc -ne 0 && $rc -ne 3 ]]; then
  cat "$ERR_FILE" >&2
  exit $rc
fi

TESTS=()
while IFS= read -r line; do [[ -n "$line" ]] && TESTS+=("$line"); done < <(printf '%s\n' "$QUERY_OUT" | sort)

if [[ ${#TESTS[@]} -eq 0 ]]; then
  echo "No cc_test targets are affected. Nothing to run."
  exit 0
fi

echo
echo "Affected cc_test targets (${#TESTS[@]}):"
printf '  %s\n' "${TESTS[@]}"

# --- 4. Run them -------------------------------------------------------------
if [[ $LIST_ONLY -eq 1 ]]; then exit 0; fi
echo
bazel test "${TESTS[@]}"
